import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/presentation/utils/ingredient_insights.dart';

void main() {
  group('IngredientInsights', () {
    test('flags high-risk ingredients with plain-language labels', () {
      final ingredients = [
        const Ingredient(
          id: 'sugar',
          name: 'Sugar',
          description: 'Added sugar',
        ),
        const Ingredient(
          id: 'salt',
          name: 'Salt',
          description: 'Sodium added for flavour',
        ),
        const Ingredient(
          id: 'citric-acid',
          name: 'Citric Acid',
          description: 'Acidifier used in soft drinks',
        ),
      ];

      final summary = IngredientInsights.analyze(ingredients);

      expect(summary.summary.toLowerCase(), contains('high'));
      expect(summary.flags, isNotEmpty);
      expect(summary.flags.any((flag) => flag.label == 'Added sugar'), isTrue);
      expect(summary.flags.any((flag) => flag.label == 'Salt / sodium'), isTrue);
      expect(summary.explanations, isNotEmpty);
    });

    test('recognizes cleaner ingredients as lower risk', () {
      final ingredients = [
        const Ingredient(id: 'wheat', name: 'Whole Wheat Flour'),
        const Ingredient(id: 'oil', name: 'Sunflower Oil'),
        const Ingredient(id: 'salt', name: 'Sea Salt'),
      ];

      final summary = IngredientInsights.analyze(ingredients);

      expect(summary.summary.toLowerCase(), contains('mostly'));
      expect(summary.riskLevel, 'low');
    });
  });
}
