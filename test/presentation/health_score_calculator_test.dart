import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/presentation/utils/health_score_calculator.dart';

void main() {
  const calculator = HealthScoreCalculator();

  group('HealthScoreCalculator', () {
    test('scores a balanced product well and lists positives', () {
      final score = calculator.calculate(
        nutrition: const Nutrition(
          calories: 250,
          protein: 14,
          fat: 3,
          saturatedFat: 0.5,
          carbohydrates: 30,
          sugar: 2,
          fiber: 4,
          sodium: 60,
          servingSize: '100 g',
        ),
      );

      expect(score.overallScore, greaterThanOrEqualTo(70));
      expect(score.warnings, isEmpty);
      expect(score.positives, isNotEmpty);
      expect(score.positives!.any((p) => p.contains('Low sugar')), isTrue);
    });

    test('warns on high sugar, sodium and saturated fat', () {
      final score = calculator.calculate(
        nutrition: const Nutrition(
          calories: 500,
          fat: 22,
          saturatedFat: 9,
          sugar: 32,
          sodium: 800,
          servingSize: '100 g',
        ),
      );

      expect(score.overallScore, lessThan(40));
      expect(
        score.warnings!.any((w) => w.contains('Very high sugar')),
        isTrue,
      );
      expect(
        score.warnings!.any((w) => w.contains('Very high sodium')),
        isTrue,
      );
      expect(
        score.warnings!.any((w) => w.contains('saturated fat')),
        isTrue,
      );
      expect(score.recommendations, isNotEmpty);
    });

    test('clamps the final score into 0..100', () {
      // Every bad marker at once cannot produce a negative score.
      final score = calculator.calculate(
        nutrition: const Nutrition(
          calories: 900,
          fat: 40,
          saturatedFat: 20,
          sugar: 60,
          sodium: 2000,
        ),
      );
      expect(score.overallScore, inInclusiveRange(0, 100));
    });

    test('uses ingredient list length as a proxy without nutrition data', () {
      final shortList = calculator.calculate(
        nutrition: null,
        ingredients: [
          Ingredient(id: 'tomato', name: 'Tomato'),
          Ingredient(id: 'onion', name: 'Onion'),
          Ingredient(id: 'salt', name: 'Salt'),
        ],
      );
      expect(shortList.overallScore, 68);

      final longList = calculator.calculate(
        nutrition: null,
        ingredients: List.generate(
          10,
          (i) => Ingredient(id: 'i$i', name: 'Ingredient $i'),
        ),
      );
      expect(longList.overallScore, 42);
      expect(
        longList.warnings!.any((w) => w.contains('highly processed')),
        isTrue,
      );
    });

    test('returns an unknown score when no data exists', () {
      final score = calculator.calculate(nutrition: null, ingredients: null);
      expect(score.overallScore, isNull);
      expect(score.warnings, isNotEmpty);
    });

    test('is deterministic across calls', () {
      final nutrition = const Nutrition(sugar: 12, sodium: 300);
      final first = calculator.calculate(nutrition: nutrition);
      final second = calculator.calculate(nutrition: nutrition);
      expect(first.overallScore, second.overallScore);
      expect(first, second);
    });
  });
}
