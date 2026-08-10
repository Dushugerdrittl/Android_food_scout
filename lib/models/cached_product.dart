import 'product.dart';

/// Snapshot of a successful product lookup stored in the Firestore cache.
///
/// Pairs the fetched [Product] with the UTC time it was cached so the
/// `ProductCachePolicy` can decide when the entry is stale.
class CachedProduct {
  const CachedProduct({required this.product, required this.cachedAt});

  /// The cached product snapshot.
  final Product product;

  /// UTC timestamp when the lookup was cached (cache-entry metadata).
  final DateTime cachedAt;
}