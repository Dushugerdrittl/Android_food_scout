import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/presentation/utils/product_comparison.dart';

void main() {
  group('ProductComparison', () {
    test(
      'correctly identifies the healthier product when one has higher score',
      () {
        final healthyProduct = Product(
          barcode: '111',
          name: 'Oat Cereal',
          nutrition: const Nutrition(
            calories: 350,
            protein: 10,
            fat: 5,
            carbohydrates: 65,
            sugar: 5,
            sodium: 200,
            fiber: 8,
          ),
          ingredients: [
            const Ingredient(id: 'oats', name: 'Whole Oats'),
            const Ingredient(id: 'honey', name: 'Honey'),
            const Ingredient(id: 'salt', name: 'Sea Salt'),
          ],
        );

        final unhealthyProduct = Product(
          barcode: '222',
          name: 'Sugar Bombs',
          nutrition: const Nutrition(
            calories: 420,
            protein: 2,
            fat: 8,
            carbohydrates: 85,
            sugar: 45,
            sodium: 450,
            fiber: 1,
          ),
          ingredients: [
            const Ingredient(id: 'sugar', name: 'Sugar'),
            const Ingredient(id: 'corn', name: 'Corn Syrup'),
            const Ingredient(id: 'salt', name: 'Salt'),
          ],
        );

        final result = ProductComparison.compare(
          healthyProduct,
          unhealthyProduct,
        );

        expect(result.winner, 'A');
        expect(result.recommendation, contains('Oat Cereal'));
        expect(
          result.recommendation,
          contains('higher estimated nutrition score'),
        );
        expect(result.detailedFindings, isNotEmpty);
      },
    );

    test('handles products with very similar profiles', () {
      final productA = Product(
        barcode: '333',
        name: 'Whole Grain A',
        nutrition: const Nutrition(
          calories: 360,
          protein: 8,
          fat: 2,
          carbohydrates: 75,
          sugar: 0,
          sodium: 5,
          fiber: 3,
        ),
        ingredients: [const Ingredient(id: 'grain1', name: 'Brown Rice')],
      );

      final productB = Product(
        barcode: '444',
        name: 'Whole Grain B',
        nutrition: const Nutrition(
          calories: 361,
          protein: 8,
          fat: 2,
          carbohydrates: 75,
          sugar: 0,
          sodium: 5,
          fiber: 3,
        ),
        ingredients: [const Ingredient(id: 'grain2', name: 'Quinoa')],
      );

      final result = ProductComparison.compare(productA, productB);

      // With nearly identical scores, winner should be based on ingredient risk.
      expect(result.winner, isNotNull);
      expect(['A', 'B', 'tie'], contains(result.winner));
    });

    test('generates meaningful comparison findings', () {
      final lowerCal = Product(
        barcode: '555',
        name: 'Light Version',
        nutrition: const Nutrition(
          calories: 200,
          protein: 5,
          fat: 2,
          carbohydrates: 40,
          sugar: 3,
          sodium: 100,
          fiber: 2,
        ),
        ingredients: [const Ingredient(id: 'rice', name: 'Rice')],
      );

      final higherCal = Product(
        barcode: '666',
        name: 'Regular Version',
        nutrition: const Nutrition(
          calories: 350,
          protein: 8,
          fat: 5,
          carbohydrates: 65,
          sugar: 8,
          sodium: 250,
          fiber: 2,
        ),
        ingredients: [
          const Ingredient(id: 'oil', name: 'Sunflower Oil'),
          const Ingredient(id: 'rice', name: 'Rice'),
        ],
      );

      final result = ProductComparison.compare(lowerCal, higherCal);

      expect(result.detailedFindings, isNotEmpty);
      expect(
        result.detailedFindings.any((f) => f.contains('calories')),
        isTrue,
      );
    });

    test(
      'does not invent a winner when both products lack assessment data',
      () {
        final result = ProductComparison.compare(
          Product(barcode: '777', name: 'Unknown A'),
          Product(barcode: '888', name: 'Unknown B'),
        );

        expect(result.scoreA, isNull);
        expect(result.scoreB, isNull);
        expect(result.winner, 'tie');
        expect(result.recommendation, contains('No clear comparison'));
      },
    );

    test('includes the user food profile in alternative comparisons', () {
      final result = ProductComparison.compare(
        Product(
          barcode: '901',
          name: 'Peanut snack',
          ingredients: const [Ingredient(id: 'peanut', name: 'Peanut flour')],
          nutrition: const Nutrition(sugar: 10),
        ),
        Product(
          barcode: '902',
          name: 'Rice snack',
          ingredients: const [Ingredient(id: 'rice', name: 'Rice')],
          nutrition: const Nutrition(sugar: 5),
        ),
        selectedAllergens: const ['peanut'],
        nutritionGoals: const ['lowerSugar'],
      );

      expect(
        result.detailedFindings.any(
          (finding) =>
              finding.contains('Peanut snack') &&
              finding.contains('possible match for Peanuts'),
        ),
        isTrue,
      );
      expect(
        result.detailedFindings.any(
          (finding) =>
              finding.contains('Rice snack') &&
              finding.contains('Sugar: 5 g per 100 g'),
        ),
        isTrue,
      );
    });
  });
}
