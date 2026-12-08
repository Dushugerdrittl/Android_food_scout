import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/presentation/utils/nutrition_portion.dart';

void main() {
  test('parses package portions expressed in grams or kilograms', () {
    expect(NutritionPortion.servingGrams('1 packet (50 g)'), 50);
    expect(NutritionPortion.servingGrams('0.2 kg'), 200);
    expect(NutritionPortion.servingGrams('1 cup'), isNull);
  });

  test('scales known label nutrients to a portion and preserves unknowns', () {
    const nutrition = Nutrition(
      calories: 400,
      sugar: 20,
      sodium: 800,
      protein: null,
    );

    final portion = NutritionPortion.forGrams(nutrition, 50);

    expect(portion.calories, 200);
    expect(portion.sugar, 10);
    expect(portion.sodium, 400);
    expect(portion.protein, isNull);
    expect(portion.servingSize, '50 g');
  });

  test('rejects invalid portion amounts', () {
    expect(
      () => NutritionPortion.forGrams(const Nutrition(), double.infinity),
      throwsArgumentError,
    );
  });
}
