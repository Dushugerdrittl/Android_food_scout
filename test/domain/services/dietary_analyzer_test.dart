import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/domain/entities/dietary_tag.dart';
import 'package:scout_analysis/domain/services/dietary_analyzer.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/shared/enums/dietary_preference.dart';
import 'package:scout_analysis/shared/enums/nova_group.dart';

Ingredient _ing(String id, String name) => Ingredient(id: id, name: name);

void main() {
  const analyzer = DietaryAnalyzer();

  group('DietaryAnalyzer', () {
    test('flags ultra-processed from category cues', () {
      final product = Product(
        barcode: '8901058202540',
        name: 'Instant Noodles Masala',
        categories: const ['Instant Noodles', 'Snacks'],
        ingredients: [
          _ing('wheat_flour', 'Wheat flour'),
          _ing('palm_oil', 'Palm oil'),
          _ing('salt', 'Salt'),
          _ing('e621', 'Monosodium glutamate'),
          _ing('e102', 'Tartrazine (E102)'),
        ],
      );

      final tag = analyzer.analyze(product);
      expect(tag.novaGroup, NovaGroup.ultraProcessed);
      expect(tag.highRiskAdditives, contains('E621'));
      expect(tag.highRiskAdditives, contains('E102'));
      expect(tag.allergens, contains('gluten'));
    });

    test('detects high-risk E-codes and names from ingredient names', () {
      final product = Product(
        barcode: '1',
        name: 'Drink',
        ingredients: const [
          Ingredient(id: 'water', name: 'Water'),
          Ingredient(id: 'sugar', name: 'Sugar'),
          Ingredient(id: 'e211', name: 'E211 Sodium benzoate'),
          Ingredient(id: 'a', name: 'Sunset yellow'),
        ],
      );

      final tag = analyzer.analyze(product);
      expect(tag.highRiskAdditives, contains('E211'));
      expect(tag.highRiskAdditives, contains('E110'));
    });

    test('flags a simple vegetable product as vegan & varied diets', () {
      final product = Product(
        barcode: '2',
        name: 'Mixed Vegetables',
        categories: const ['Fresh Vegetables'],
        ingredients: [
          _ing('tomato', 'Tomato'),
          _ing('onion', 'Onion'),
          _ing('pea', 'Green peas'),
        ],
      );

      final tag = analyzer.analyze(product);
      expect(tag.satisfies(DietaryPreference.vegan), isTrue);
      expect(tag.satisfies(DietaryPreference.vegetarian), isTrue);
      expect(tag.satisfies(DietaryPreference.glutenFree), isTrue);
      expect(tag.satisfies(DietaryPreference.palmOilFree), isTrue);
      expect(tag.satisfies(DietaryPreference.nutFree), isTrue);
      expect(tag.satisfies(DietaryPreference.dairyFree), isTrue);
      expect(tag.novaGroup, NovaGroup.minimallyProcessed);
    });

    test('does not flag a dairy dessert as vegan or dairy-free', () {
      final product = Product(
        barcode: '3',
        name: 'Creamy Dessert',
        ingredients: [
          _ing('milk', 'Milk'),
          _ing('sugar', 'Sugar'),
          _ing('cream', 'Cream'),
        ],
      );

      final tag = analyzer.analyze(product);
      expect(tag.satisfies(DietaryPreference.vegan), isFalse);
      expect(tag.satisfies(DietaryPreference.dairyFree), isFalse);
      expect(tag.allergens, contains('dairy'));
    });

    test('adds low-sodium flag when sodium is low', () {
      final product = Product(
        barcode: '4',
        name: 'Low Salt Crackers',
        nutrition: const Nutrition(sodium: 40),
        ingredients: const [Ingredient(id: 'flour', name: 'Wheat flour')],
      );

      final tag = analyzer.analyze(product);
      expect(tag.satisfies(DietaryPreference.lowSodium), isTrue);
    });

    test('returns a well-formed default for a product with no data', () {
      final product = Product(barcode: '5', name: 'Mystery');
      final tag = analyzer.analyze(product);
      expect(tag.novaGroup, NovaGroup.minimallyProcessed);
      expect(tag.dietaryFlags, isNotEmpty);
      expect(tag.highRiskAdditives, isEmpty);
      expect(tag.allergens, isEmpty);
    });
  });
}
