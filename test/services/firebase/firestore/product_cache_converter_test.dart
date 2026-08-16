import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/firebase/firestore/converters/product_cache_converter.dart';

const _product = Product(
  barcode: '8901058202540',
  name: 'Maggi 2 Minute Noodles Masala',
  brand: 'Nestlé Maggi',
  imageUrl: 'https://example.com/front.png',
  nutrition: Nutrition(calories: 375, protein: 8.5, sodium: 450),
  ingredients: [
    Ingredient(id: 'noodles', name: 'noodles'),
    Ingredient(id: 'spices', name: 'spices'),
  ],
  categories: ['instant-noodles', 'snacks'],
  country: 'IN',
);

void main() {
  group('ProductCacheConverter', () {
    const converter = ProductCacheConverter();

    test('round-trips a CachedProduct through map form', () {
      final cachedAt = DateTime.utc(2026, 8, 6, 12, 30);
      final entry = CachedProduct(product: _product, cachedAt: cachedAt);

      final map = converter.toMap(entry);
      final restored = converter.fromMap(map, documentId: '8901058202540');

      expect(map['barcode'], '8901058202540');
      expect(map['cachedAt'], '2026-08-06T12:30:00.000Z');
      expect(map['product'], isA<Map>());

      expect(restored.cachedAt, cachedAt);
      expect(restored.product, _product);
    });

    test('throws FormatException when product map missing', () {
      expect(
        () => converter.fromMap({'barcode': '1', 'cachedAt': 'x'}, documentId: '1'),
        throwsFormatException,
      );
    });
  });
}