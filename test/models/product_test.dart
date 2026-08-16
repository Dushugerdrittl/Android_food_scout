import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/shared/enums/ingredient_source.dart';
import 'package:scout_analysis/shared/enums/ingredient_status.dart';
import 'package:scout_analysis/shared/enums/product_identification_status.dart';

void main() {
  final product = Product(
    barcode: '8901058000818',
    name: 'Maggi 2 Minute Noodles Masala',
    identificationStatus: ProductIdentificationStatus.found,
    brand: 'Nestlé Maggi',
    imageUrl: 'https://example.com/maggi.png',
    nutrition: Nutrition(
      calories: 371,
      protein: 8.6,
      carbohydrates: 61.1,
      fat: 15.3,
      sugar: 5.2,
      fiber: 2.9,
      sodium: 1320,
      servingSize: '100 g',
    ),
    ingredients: [
      Ingredient(
        id: 'wheat_flour',
        name: 'Wheat flour',
        status: IngredientStatus.available,
        source: IngredientSource.openFoodFacts,
      ),
      Ingredient(
        id: 'palm_oil',
        name: 'Palm oil',
        status: IngredientStatus.available,
        source: IngredientSource.openFoodFacts,
      ),
      Ingredient(
        id: 'salt',
        name: 'Salt',
        status: IngredientStatus.available,
        source: IngredientSource.openFoodFacts,
      ),
    ],
    categories: ['Instant Noodles', 'Snacks'],
    country: 'IN',
    createdAt: DateTime.utc(2026, 8, 5),
    updatedAt: DateTime.utc(2026, 8, 5, 10),
    ingredientSource: IngredientSource.openFoodFacts,
  );

  test('Product JSON round-trips all fields', () {
    final json = product.toJson();
    final decoded = Product.fromJson(json);

    expect(decoded, product, reason: 'fromJson(toJson(x)) must equal x');
    expect(json['barcode'], '8901058000818');
    expect(json['name'], 'Maggi 2 Minute Noodles Masala');
    expect(json['brand'], 'Nestlé Maggi');
    expect(json['imageUrl'], 'https://example.com/maggi.png');
    expect((json['nutrition'] as Map)['sodium'], 1320);
    expect((json['nutrition'] as Map)['servingSize'], '100 g');
    expect(json['ingredients'], isA<List>());
    expect((json['ingredients'] as List).length, 3);
    expect(json['categories'], ['Instant Noodles', 'Snacks']);
    expect(json['country'], 'IN');
    expect(json['createdAt'], '2026-08-05T00:00:00.000Z');
    expect(json['updatedAt'], '2026-08-05T10:00:00.000Z');
    expect(json['identificationStatus'], 'found');
    expect(json['ingredientSource'], 'openFoodFacts');
    expect(json['verificationStatus'], 'unknown');
  });

  test('Product is immutable and supports copyWith', () {
    final changed = product.copyWith(brand: 'Nestlé');
    expect(changed.brand, 'Nestlé');
    expect(product.brand, 'Nestlé Maggi', reason: 'original unchanged');
  });

  test('Product equality is value-based and hash-code consistent', () {
    expect(product, Product.fromJson(product.toJson()));
    expect(product.hashCode, Product.fromJson(product.toJson()).hashCode);
  });
}