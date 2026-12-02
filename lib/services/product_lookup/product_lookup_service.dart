import 'dart:async';

import 'package:logger/logger.dart';

import '../../core/errors/failure.dart';
import '../../core/logging.dart';
import '../../core/utils/result.dart';
import '../../core/utils/lru_cache.dart';
import '../../data/repositories/firestore/product_repository.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../domain/services/dietary_analyzer.dart';
import '../../models/cached_product.dart';
import '../../models/product.dart';
import '../cache/local_product_cache_repository.dart';
import 'product_lookup_outcome.dart';

/// Orchestrates the barcode → product lookup pipeline.
///
/// Flow (no OCR involvement — this path handles registered barcodes only):
///
/// ```text
/// lookupBarcode(barcode)
///   │ 1. validate barcode
///   │ 2. On-device cache (Hive) — only layer available when offline
///   │   ├─ fresh hit → return Success(product)
///   │   └─ miss/stale/cache-error → continue
///   │ 3. Cloud cache (Firestore products/{barcode})
///   │   ├─ hit  → warm device cache → return Success(product)
///   │   └─ miss → continue
///   │ 4. Query the provider fallback chain (OFF → Spoonacular → UPCItemDB)
///   │   ├─ found → stamp timestamps, persist to Firestore + device
///   │   │          └─ return Success(product)
///   │   └─ not found → return Failure(NotFoundFailure)
///   └─ Firestore error → propagate (no remote fallback)
/// ```
///
/// Failures always surface as [AppFailure] subtypes wrapped in [Result]:
/// - [NotFoundFailure]  — barcode not in Firestore **and** unknown to every
///   provider in the fallback chain
/// - [NetworkFailure] / [ServerFailure] / [ParseFailure] — propagated from
///   the provider chain
/// - [FirestoreFailure] — Firestore read/write failed
/// - [ValidationFailure] — empty/invalid barcode
///
/// Dependencies are injected so tests substitute fakes; no vendor SDKs are
/// imported here.
class ProductLookupService {
  ProductLookupService({
    required this._productRepository,
    required this._productDataProvider,
    required this._localCache,
    DietaryAnalyzer? analyzer,
    AppLogger? logger,
  })  : _analyzer = analyzer ?? const DietaryAnalyzer(),
        _logger = logger ?? AppLogger(category: 'ProductLookup');

  final ProductRepository _productRepository;
  final ProductDataProvider _productDataProvider;
  final LocalProductCacheRepository _localCache;
  final DietaryAnalyzer _analyzer;
  final AppLogger _logger;

  /// In-memory LRU cache for hot products (avoids Hive/Firestore deserialization).
  final LruCache<String, Product> _memoryCache = LruCache(maxSize: 200);

  /// Looks up [barcode]: device cache → Firestore → provider chain.
  ///
  /// When the provider returns a product, it is stamped and persisted to
  /// Firestore (`products/{barcode}`) and the device cache, so subsequent
  /// scans are served locally — including fully offline.
  Future<Result<Product>> lookupBarcode(String barcode) async {
    final ctx = _logger.start('lookupBarcode', extra: {'barcode': barcode});
    if (barcode.trim().isEmpty) {
      ctx.error('validation failed: empty barcode');
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }

    // 0. In-memory LRU cache — fastest path, avoids Hive/Firestore deserialization.
    final memoryHit = _memoryCache.get(barcode);
    if (memoryHit != null) {
      ctx.success('hit: memory cache');
      return Success(memoryHit);
    }

    // 1. On-device cache — the only layer available when offline. Cache
    //    errors are non-fatal: fall through to the remote layers.
    final local = await _localCache.getCached(barcode);
    switch (local) {
      case Success(:final value) when value != null:
        _memoryCache.put(barcode, value.product);
        ctx.success('hit: local cache');
        return Success(value.product);
      case Success():
        ctx.log(Level.info, 'miss: local cache', extra: {});
        break; // fresh miss → fall through to remote layers
      case Failure():
        ctx.log(Level.info, 'error: local cache (non-fatal)', extra: {});
        break; // cache failure is non-fatal → fall through to remote layers
    }

    // 2. Cloud cache (Firestore products/{barcode}).
    final cached = await _productRepository.getProduct(barcode);
    switch (cached) {
      case Success(:final value) when value != null:
        _memoryCache.put(barcode, value);
        await _warmDeviceCache(value);
        ctx.success('hit: Firestore');
        return Success(value);
      case Success():
        ctx.log(Level.info, 'miss: Firestore', extra: {});
        break; // cache miss → fall through to the remote provider
      case Failure(:final error):
        ctx.error('error: Firestore', error: error);
        return Failure(error);
    }

    // 3. Remote provider chain (OFF → Spoonacular → UPCItemDB), persisted to
    //    Firestore + device.
    final remote = await _productDataProvider.lookupBarcode(barcode);
    switch (remote) {
      case Success(:final value):
        final stamped = _stampTimestamps(value);
        _memoryCache.put(barcode, stamped);

        // Best-effort persist: a write failure must not mask a successful
        // lookup — the product is still valid for this request.
        await _productRepository.saveProduct(stamped);
        await _warmDeviceCache(stamped);
        ctx.success('hit: provider chain');
        return Success(stamped);

      case Failure(:final error):
        ctx.error('miss: provider chain', error: error);
        return Failure(error);
    }
  }

  /// Stale-while-revalidate lookup that distinguishes found, not-found and
  /// error outcomes for the "product not found" card flow.
  ///
  /// Fast path: a device-cache hit returns the product immediately and kicks
  /// off a background revalidation against Firestore + the provider chain (the
  /// fresh result replaces the cache when it lands) — the caller never blocks
  /// on the network. A cache miss performs a blocking [lookupBarcode].
  ///
  /// An unknown barcode resolves to [ProductNotFound] (NOT a [Failure]) so the
  /// scanner can show an informative card without polluting recent scans with
  /// a generic "Unknown product" row.
  Future<Result<ProductLookupOutcome>> lookupDetailed(String barcode) async {
    if (barcode.trim().isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }

    // 1. On-device cache hit → return immediately, revalidate in background.
    final cached = await _localCache.getCached(barcode);
    switch (cached) {
      case Success(:final value) when value != null:
        _memoryCache.put(barcode, value.product);
        unawaited(_revalidateInBackground(barcode));
        return Success(
          ProductFound(
            value.product,
            fromCache: true,
            isStale: false,
          ),
        );
      case Success():
      case Failure():
        // No usable cache entry — fall through to a blocking lookup.
        break;
    }

    // 2. Blocking path: device cache → Firestore → provider chain.
    final result = await lookupBarcode(barcode);
    return switch (result) {
      Success(:final value) => Success(ProductFound(value)),
      Failure(:final error) when error is NotFoundFailure =>
        Success(ProductNotFound(barcode)),
      Failure(:final error) => Success(ProductLookupError(error)),
    };
  }

  /// Refreshes [barcode] from the cloud cache + provider chain in the
  /// background, then updates the in-memory cache. Non-fatal: the value we
  /// already returned to the caller remains valid while this runs.
  Future<void> _revalidateInBackground(String barcode) async {
    try {
      final result = await lookupBarcode(barcode);
      if (result case Success(:final value)) {
        _memoryCache.put(barcode, value);
      }
    } on Object catch (error) {
      _logger.log(Level.warning, 'background revalidation failed', error: error);
    }
  }

  /// Writes [product] into the on-device cache (best-effort, non-fatal),
  /// attaching a freshly computed [DietaryTag] so dietary filtering works
  /// fully offline on subsequent scans.
  Future<void> _warmDeviceCache(Product product) async {
    await _localCache.cacheProduct(
      CachedProduct(
        product: product,
        cachedAt: DateTime.now().toUtc(),
        dietaryTag: _analyzer.analyze(product),
      ),
    );
  }

  Product _stampTimestamps(Product product) {
    final now = DateTime.now().toUtc();
    return product.copyWith(
      createdAt: product.createdAt ?? now,
      updatedAt: now,
    );
  }

  /// Persists a user-submitted product (e.g. crowd-sourced ingredients captured
  /// via OCR) to Firestore and the on-device cache.
  ///
  /// Write failures are surfaced as [Failure] (unlike the best-effort lookup
  /// persist) because submission is the *intent* of the operation — a failed
  /// save should be reported to the user rather than silently swallowed.
  Future<Result<Product>> saveUserSubmission(Product product) async {
    final saved = await _productRepository.saveProduct(product);
    switch (saved) {
      case Success():
        _warmDeviceCache(product); // fire-and-forget, non-fatal
        return Success(product);
      case Failure(:final error):
        return Failure(error);
    }
  }

  /// Searches products by keyword: on-device cache first (works fully offline),
  /// then the provider chain. Results are merged and de-duplicated by barcode,
  /// with cached matches listed first.
  ///
  /// When every remote source fails, cached matches still answer the query;
  /// the remote error is only propagated when the device cache has nothing.
  Future<Result<List<Product>>> searchProducts(String query) async {
    final term = query.trim();
    if (term.isEmpty) return const Success(<Product>[]);

    // 1. On-device cache — searchable offline (cache failures are non-fatal).
    final cached = await _localCache.searchCached(term);
    final localHits = switch (cached) {
      Success(:final value) => value,
      Failure() => const <Product>[],
    };

    // 2. Provider chain (OFF → Spoonacular → UPCItemDB).
    final remote = await _productDataProvider.searchProduct(term);
    return switch (remote) {
      Success(:final value) => Success(_mergeByBarcode(localHits, value)),
      // Offline-first: return what the device knows instead of an error.
      Failure(:final error) =>
        localHits.isEmpty ? Failure(error) : Success(localHits),
    };
  }

  /// Merges [local] then [remote] results, de-duplicating by barcode (first
  /// occurrence wins, so a cached snapshot is never replaced by a remote row).
  List<Product> _mergeByBarcode(List<Product> local, List<Product> remote) {
    final byBarcode = <String, Product>{};
    for (final product in local) {
      byBarcode.putIfAbsent(product.barcode, () => product);
    }
    for (final product in remote) {
      byBarcode.putIfAbsent(product.barcode, () => product);
    }
    return byBarcode.values.toList();
  }
}
