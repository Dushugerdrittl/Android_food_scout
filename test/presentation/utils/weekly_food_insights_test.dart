import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/user_choice.dart';
import 'package:scout_analysis/presentation/utils/weekly_food_insights.dart';

void main() {
  final now = DateTime.utc(2026, 12, 2, 12);

  UserChoice entry({
    required String id,
    DateTime? consumedAt,
    double? grams,
    Nutrition? nutrition,
  }) => UserChoice(
    id: id,
    productName: id,
    score: null,
    riskLevel: null,
    scannedAt: consumedAt ?? now,
    consumedAt: consumedAt,
    consumedGrams: grams,
    nutrition: nutrition,
  );

  test(
    'counts only explicitly logged food and scales label values by grams',
    () {
      final report = WeeklyFoodInsights.analyze([
        entry(
          id: 'half',
          consumedAt: now.subtract(const Duration(days: 1)),
          grams: 50,
          nutrition: const Nutrition(calories: 400, sugar: 20, sodium: 300),
        ),
        entry(
          id: 'full',
          consumedAt: now.subtract(const Duration(days: 2)),
          grams: 100,
          nutrition: const Nutrition(calories: 100, sugar: 5),
        ),
        entry(id: 'scan-only', nutrition: const Nutrition(calories: 900)),
        entry(
          id: 'older-than-week',
          consumedAt: now.subtract(const Duration(days: 8)),
          grams: 100,
          nutrition: const Nutrition(calories: 900),
        ),
      ], now: now);

      expect(report.loggedFoodCount, 2);
      expect(report.withNutritionCount, 2);
      expect(report.calories, 300);
      expect(report.sugarGrams, 15);
      expect(report.sodiumMilligrams, 150);
      expect(report.fiberGrams, isNull);
    },
  );

  test('reports missing nutrition without treating it as zero intake', () {
    final report = WeeklyFoodInsights.analyze([
      entry(id: 'no-label', consumedAt: now, grams: 75),
    ], now: now);

    expect(report.loggedFoodCount, 1);
    expect(report.withNutritionCount, 0);
    expect(report.calories, isNull);
    expect(report.sugarGrams, isNull);
  });
}
