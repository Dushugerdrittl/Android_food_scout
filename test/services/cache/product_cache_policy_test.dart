import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/cache/product_cache_policy.dart';

const _product = Product(
  barcode: '8901058202540',
  name: 'Maggi 2 Minute Noodles Masala',
  brand: 'Nestlé Maggi',
  nutrition: Nutrition(calories: 375, protein: 8.5),
  ingredients: [
    Ingredient(id: 'noodles', name: 'noodles'),
    Ingredient(id: 'spices', name: 'spices'),
  ],
);

void main() {
  final now = DateTime.utc(2026, 8, 6, 12);
  var current = now;
  final policy = ProductCachePolicy(now: () => current);

  CachedProduct entry(DateTime cachedAt) => CachedProduct(
        product: _product,
        cachedAt: cachedAt,
      );

  group('ProductCachePolicy (30-day TTL, injectable clock)', () {
    test('defaults to a 30-day TTL', () {
      const policy = ProductCachePolicy();
      expect(policy.ttl, const Duration(days: 30));
    });

    test('fresh when cached within TTL', () {
      expect(policy.isFresh(entry(now.subtract(const Duration(days: 29)))), isTrue);
      expect(policy.isStale(entry(now.subtract(const Duration(days: 29)))), isFalse);
    });

    test('stale exactly at TTL boundary (30 days)', () {
      expect(policy.isFresh(entry(now.subtract(const Duration(days: 30)))), isFalse);
      expect(policy.isStale(entry(now.subtract(const Duration(days: 30)))), isTrue);
    });

    test('stale past TTL and clock advances to stale verdict', () {
      expect(policy.isFresh(entry(now.subtract(const Duration(days: 31)))), isFalse);

      current = now.add(const Duration(days: 1));
      // Cached 30 days ago, now 31 days later → stale
      expect(policy.isStale(entry(now.subtract(const Duration(days: 30)))), isTrue);
    });
  });
}