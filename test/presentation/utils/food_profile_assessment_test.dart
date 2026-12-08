import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/presentation/utils/food_profile_assessment.dart';

void main() {
  test('matches selected allergens in ingredient names and aliases', () {
    final assessment = FoodProfileAssessment.evaluate(
      product: Product(
        barcode: '123',
        name: 'Snack',
        ingredients: const [
          Ingredient(
            id: 'legume',
            name: 'Legume flour',
            aliases: ['Groundnut flour'],
          ),
        ],
      ),
      selectedAllergens: const ['peanut', 'egg'],
      nutritionGoals: const [],
    );

    expect(assessment.hasIngredientData, isTrue);
    expect(assessment.matchedAllergens, ['Peanuts']);
  });

  test('does not flag partial-word matches and never clears missing data', () {
    final assessment = FoodProfileAssessment.evaluate(
      product: Product(
        barcode: '123',
        name: 'Snack',
        ingredients: const [Ingredient(id: 'eggplant', name: 'Eggplant')],
      ),
      selectedAllergens: const ['egg'],
      nutritionGoals: const [],
    );
    final missing = FoodProfileAssessment.evaluate(
      product: Product(barcode: '456', name: 'Unknown'),
      selectedAllergens: const ['egg'],
      nutritionGoals: const [],
    );

    expect(assessment.matchedAllergens, isEmpty);
    expect(assessment.hasIngredientData, isTrue);
    expect(missing.hasIngredientData, isFalse);
    expect(missing.matchedAllergens, isEmpty);
  });

  test('shows reported nutrition observations for selected goals', () {
    final assessment = FoodProfileAssessment.evaluate(
      product: Product(
        barcode: '123',
        name: 'Snack',
        nutrition: const Nutrition(sugar: 12, sodium: 300),
      ),
      selectedAllergens: const [],
      nutritionGoals: const ['lowerSugar', 'lowerSodium', 'moreFiber'],
    );

    expect(assessment.goalObservations, [
      'Sugar: 12 g per 100 g.',
      'Sodium: 300 mg per 100 g.',
      'Fibre: not listed.',
    ]);
  });
}
