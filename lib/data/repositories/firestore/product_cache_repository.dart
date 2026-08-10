import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import '../../../models/cached_product.dart';
import '../../../services/firebase/firestore/firestore_service.dart';

/// Contract for the Firestore product-lookup cache (`product_cache/{barcode}`).
abstract interface class ProductCacheRepository {
  /// Reads a cached lookup by [barcode], or `null` when absent.
  Future<Result<CachedProduct?>> getCached(String barcode);

  /// Stores a successful lookup under [barcode] with a `cachedAt` timestamp.
  Future<Result<void>> cacheProduct(CachedProduct entry);

  /// Removes the cached entry for [barcode]. No-op when absent.
  Future<Result<void>> evict(String barcode);
}

/// Firestore-backed [ProductCacheRepository].
///
/// `cachedAt` is written at [DateTime.now] (UTC) via [ProductCachePolicy]'s
/// clock contract. Stale entries are evicted lazily: callers treat
/// [getCached]'s stale result as a miss, and the next fresh lookup's
/// [cacheProduct] overwrites it — no background job needed.
class FirestoreProductCacheRepository implements ProductCacheRepository {
  FirestoreProductCacheRepository(this._collection);

  final FirestoreCollection<CachedProduct> _collection;

  @override
  Future<Result<CachedProduct?>> getCached(String barcode) =>
      _collection.get(barcode);

  @override
  Future<Result<void>> cacheProduct(CachedProduct entry) =>
      _collection.set(entry.product.barcode, entry);

  @override
  Future<Result<void>> evict(String barcode) async {
    if (barcode.isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    return _collection.delete(barcode);
  }
}