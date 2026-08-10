import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../data/repositories/firestore/product_repository.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/cached_product.dart';
import '../../models/product.dart';
import '../cache/local_product_cache_repository.dart';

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
///   │ 4. Query Open Food Facts
///   │   ├─ found → stamp timestamps, persist to Firestore + device
///   │   │          └─ return Success(product)
///   │   └─ not found → return Failure(NotFoundFailure)
///   └─ Firestore error → propagate (no OFF fallback, matches spec)
/// ```
///
/// Failures always surface as [AppFailure] subtypes wrapped in [Result]:
/// - [NotFoundFailure]  — barcode not in Firestore **and** unknown to
///   Open Food Facts
/// - [NetworkFailure] / [ServerFailure] / [ParseFailure] — propagated from
///   the Open Food Facts provider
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
  });

  final ProductRepository _productRepository;
  final ProductDataProvider _productDataProvider;
  final LocalProductCacheRepository _localCache;

  /// Looks up [barcode]: device cache → Firestore → Open Food Facts.
  ///
  /// When the provider returns a product, it is stamped and persisted to
  /// Firestore (`products/{barcode}`) and the device cache, so subsequent
  /// scans are served locally — including fully offline.
  Future<Result<Product>> lookupBarcode(String barcode) async {
    if (barcode.trim().isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }

    // 1. On-device cache — the only layer available when offline. Cache
    //    errors are non-fatal: fall through to the remote layers.
    final local = await _localCache.getCached(barcode);
    switch (local) {
      case Success(:final value) when value != null:
        return Success(value.product);
      case Success():
        break; // fresh miss → fall through to remote layers
      case Failure():
        break; // cache failure is non-fatal → fall through to remote layers
    }

    // 2. Cloud cache (Firestore products/{barcode}).
    final cached = await _productRepository.getProduct(barcode);
    switch (cached) {
      case Success(:final value) when value != null:
        await _warmDeviceCache(value);
        return Success(value);
      case Success():
        break; // cache miss → fall through to the remote provider
      case Failure(:final error):
        return Failure(error);
    }

    // 3. Remote provider (Open Food Facts), persisted to Firestore + device.
    final remote = await _productDataProvider.lookupBarcode(barcode);
    switch (remote) {
      case Success(:final value):
        final stamped = _stampTimestamps(value);

        // Best-effort persist: a write failure must not mask a successful
        // lookup — the product is still valid for this request.
        await _productRepository.saveProduct(stamped);
        await _warmDeviceCache(stamped);
        return Success(stamped);

      case Failure(:final error):
        return Failure(error);
    }
  }

  /// Writes [product] into the on-device cache (best-effort, non-fatal).
  Future<void> _warmDeviceCache(Product product) async {
    await _localCache.cacheProduct(CachedProduct(
      product: product,
      cachedAt: DateTime.now().toUtc(),
    ));
  }

  Product _stampTimestamps(Product product) {
    final now = DateTime.now().toUtc();
    return product.copyWith(
      createdAt: product.createdAt ?? now,
      updatedAt: now,
    );
  }
}