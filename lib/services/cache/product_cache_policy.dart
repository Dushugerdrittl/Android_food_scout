import '../../models/cached_product.dart';

/// Expiration strategy for the Firestore product cache.
///
/// A cache entry is **stale** when it is older than [ttl] — currently 30 days
/// (products change rarely; OFF refreshes daily). A stale entry is treated as
/// a cache miss and evicted lazily (removed from Firestore) the next time a
/// fresh lookup writes a replacement, so no background job is required.
///
/// [now] is injectable for deterministic tests.
class ProductCachePolicy {
  const ProductCachePolicy({
    this.ttl = const Duration(days: 30),
    DateTime Function()? now,
    // ignore: prefer_initializing_formals
  }) : _now = now;

  /// Maximum age of a cache entry before it is considered stale.
  final Duration ttl;

  /// Clock for "now"; defaults to [DateTime.now] (UTC by contract).
  final DateTime Function()? _now;

  DateTime _clock() => (_now?.call() ?? DateTime.now()).toUtc();

  /// Whether [entry] is still fresh (strictly within [ttl] of [cachedAt]).
  ///
  /// An entry aged exactly [ttl] is considered expired, not fresh.
  bool isFresh(CachedProduct entry) {
    final cachedAt = entry.cachedAt.toUtc();
    return cachedAt.isAfter(_clock().subtract(ttl));
  }

  /// Whether [entry] is expired and should be evicted.
  bool isStale(CachedProduct entry) => !isFresh(entry);
}