import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/utils/lru_cache.dart';

void main() {
  group('LruCache', () {
    test('stores and retrieves by key', () {
      final cache = LruCache<String, int>(maxSize: 3);
      cache.put('a', 1);
      cache.put('b', 2);
      expect(cache.get('a'), 1);
      expect(cache.get('b'), 2);
      expect(cache.get('c'), isNull);
    });

    test('miss returns null without mutating recency', () {
      final cache = LruCache<String, int>(maxSize: 2);
      cache.put('a', 1);
      cache.put('b', 2);
      expect(cache.get('missing'), isNull);
      expect(cache.length, 2);
    });

    test('evicts least-recently-used entry when at capacity', () {
      final cache = LruCache<String, int>(maxSize: 2);
      cache.put('a', 1);
      cache.put('b', 2);
      cache.get('a'); // a is now most-recent
      cache.put('c', 3); // should evict b (least recent)
      expect(cache.get('a'), 1);
      expect(cache.get('b'), isNull);
      expect(cache.get('c'), 3);
      expect(cache.length, 2);
    });

    test('re-putting an existing key refreshes recency', () {
      final cache = LruCache<String, int>(maxSize: 2);
      cache.put('a', 1);
      cache.put('b', 2);
      cache.put('a', 10); // refresh a
      cache.put('c', 3); // should evict b, not a
      expect(cache.get('a'), 10);
      expect(cache.get('b'), isNull);
    });

    test('clear empties the cache', () {
      final cache = LruCache<String, int>(maxSize: 2);
      cache.put('a', 1);
      cache.clear();
      expect(cache.length, 0);
      expect(cache.get('a'), isNull);
    });
  });
}