import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../models/cached_product.dart';
import '../../models/product.dart';
import '../firebase/firestore/converters/product_cache_converter.dart';
import 'key_value_store.dart';
import 'product_cache_policy.dart';

/// Contract for the on-device product-lookup cache (offline layer).
///
/// Mirrors the Firestore `product_cache` contract but is backed by Hive so a
/// product scanned once stays available offline. Entries share the same
/// 30-day TTL ([ProductCachePolicy]) and the box is bounded to [maxEntries] —
/// the oldest entries are evicted first, so the device never grows unbounded.
abstract interface class LocalProductCacheRepository {
  /// Returns the cached product for [barcode], or `null` when absent or stale
  /// (a stale entry is lazily evicted on read).
  Future<Result<CachedProduct?>> getCached(String barcode);

  /// Searches cached (fresh) products by name, brand, category, or ingredient
  /// keyword — a case-insensitive substring match, so a previously scanned
  /// product stays discoverable offline. Stale entries are lazily evicted
  /// during the scan. Returns an empty list for a blank query.
  Future<Result<List<Product>>> searchCached(String query);

  /// Stores a successful lookup, evicting the oldest entries when the box is
  /// at capacity.
  Future<Result<void>> cacheProduct(CachedProduct entry);

  /// Removes the cached entry for [barcode]. No-op when absent.
  Future<Result<void>> evict(String barcode);

  /// Removes every stale entry; returns how many were evicted.
  Future<Result<int>> evictStale();

  /// Number of cached entries currently on device.
  Future<Result<int>> size();
}

/// Hive-backed [LocalProductCacheRepository].
///
/// Values are serialized with [ProductCacheConverter] (pure Dart, same shape
/// as the Firestore `product_cache` documents) and stored as maps.
class HiveLocalProductCacheRepository implements LocalProductCacheRepository {
  HiveLocalProductCacheRepository({
    required this._store,
    this._policy = const ProductCachePolicy(),
    this.maxEntries = _defaultMaxEntries,
  });

  static const int _defaultMaxEntries = 300;

  /// Hard cap on cached lookups; oldest entries are evicted beyond this.
  final int maxEntries;

  static const ProductCacheConverter _converter =
      ProductCacheConverter.instance;

  final KeyValueStore<Map<String, dynamic>> _store;
  final ProductCachePolicy _policy;

  @override
  Future<Result<CachedProduct?>> getCached(String barcode) async {
    if (barcode.trim().isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    try {
      final raw = await _store.get(barcode);
      if (raw == null) return const Success(null);
      final entry = _converter.fromMap(raw);
      if (_policy.isStale(entry)) {
        await _store.delete(barcode); // lazy eviction
        return const Success(null);
      }
      return Success(entry);
    } on Object catch (error) {
      return Failure(CacheFailure('Local cache read failed: $error'));
    }
  }

  @override
  Future<Result<void>> cacheProduct(CachedProduct entry) async {
    try {
      await _store.put(entry.product.barcode, _converter.toMap(entry));
      await _trimToCapacity();
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Local cache write failed: $error'));
    }
  }

  @override
  Future<Result<List<Product>>> searchCached(String query) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return const Success(<Product>[]);
    try {
      final results = <Product>[];
      for (final raw in await _store.values()) {
        final entry = _converter.fromMap(raw);
        if (_policy.isStale(entry)) {
          await _store.delete(_barcodeOf(raw)); // lazy eviction
          continue;
        }
        if (_matches(entry.product, term)) results.add(entry.product);
      }
      return Success(results);
    } on Object catch (error) {
      return Failure(CacheFailure('Local cache search failed: $error'));
    }
  }

  /// Case-insensitive substring match against name, brand, categories, and
  /// ingredients.
  bool _matches(Product product, String term) {
    final haystacks = <String>[
      product.name,
      product.brand ?? '',
      ...?product.categories,
      ...?product.ingredients?.map((i) => i.name),
    ];
    return haystacks.any((text) => text.toLowerCase().contains(term));
  }

  @override
  Future<Result<void>> evict(String barcode) async {
    if (barcode.trim().isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    try {
      await _store.delete(barcode);
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Local cache eviction failed: $error'));
    }
  }

  @override
  Future<Result<int>> evictStale() async {
    try {
      var removed = 0;
      for (final raw in await _store.values()) {
        final entry = _converter.fromMap(raw);
        if (_policy.isStale(entry)) {
          await _store.delete(_barcodeOf(raw));
          removed++;
        }
      }
      return Success(removed);
    } on Object catch (error) {
      return Failure(CacheFailure('Local cache sweep failed: $error'));
    }
  }

  @override
  Future<Result<int>> size() async {
    try {
      return Success(await _store.length());
    } on Object catch (error) {
      return Failure(CacheFailure('Local cache size failed: $error'));
    }
  }

  /// Enforces [maxEntries] by dropping the oldest entries (by `cachedAt`).
  Future<void> _trimToCapacity() async {
    final current = await _store.length();
    if (current <= maxEntries) return;

    final all = await _store.values();
    all.sort(
      (a, b) => DateTime.parse(
        a['cachedAt'] as String,
      ).compareTo(DateTime.parse(b['cachedAt'] as String)),
    );
    final overflow = all.length - maxEntries;
    for (final raw in all.take(overflow)) {
      await _store.delete(_barcodeOf(raw));
    }
  }

  static String _barcodeOf(Map<String, dynamic> raw) =>
      (raw['product'] as Map)['barcode'] as String;
}
