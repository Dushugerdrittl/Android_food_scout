import 'dart:collection';

/// Bounded least-recently-used cache.
///
/// Tracks access order via [LinkedHashMap] so that [put] and [get] refresh
/// recency, and [evictLeastRecent] drops the oldest entry when at capacity.
///
/// Generic over [K] (key) and [V] (value) — used to memoize parsed
/// [Product] objects so repeated lookups (device cache → Firestore → chain)
/// skip re-deserialization / re-parsing within a session.
class LruCache<K, V> {
  LruCache({this.maxSize = _defaultMaxSize});

  static const int _defaultMaxSize = 100;

  /// Hard cap on entries; overflow evicts the least-recently-used key.
  final int maxSize;

  final LinkedHashMap<K, V> _map = LinkedHashMap<K, V>();

  /// Number of entries currently held.
  int get length => _map.length;

  /// Returns the cached value for [key], marking it most-recently-used.
  /// Returns `null` on a miss (does not mutate recency).
  V? get(K key) {
    final value = _map[key];
    if (value == null) return null;
    // Re-insert to move to the end (most recently used).
    _map.remove(key);
    _map[key] = value;
    return value;
  }

  /// Stores [value] under [key], evicting the LRU entry if at capacity.
  void put(K key, V value) {
    if (_map.containsKey(key)) {
      _map.remove(key);
    } else if (_map.length >= maxSize) {
      _map.remove(_map.keys.first); // oldest
    }
    _map[key] = value;
  }

  /// Clears all entries.
  void clear() => _map.clear();
}

/// Created with the intent of brevity. I'm a placeholder.
