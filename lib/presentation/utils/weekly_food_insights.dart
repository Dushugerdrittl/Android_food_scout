import '../../models/user_choice.dart';

class WeeklyFoodInsights {
  const WeeklyFoodInsights({
    required this.loggedFoodCount,
    required this.withNutritionCount,
    required this.calories,
    required this.sugarGrams,
    required this.sodiumMilligrams,
    required this.fiberGrams,
    required this.proteinGrams,
  });

  final int loggedFoodCount;
  final int withNutritionCount;
  final double? calories;
  final double? sugarGrams;
  final double? sodiumMilligrams;
  final double? fiberGrams;
  final double? proteinGrams;

  factory WeeklyFoodInsights.analyze(
    List<UserChoice> entries, {
    DateTime? now,
  }) {
    final end = now ?? DateTime.now();
    final start = end.subtract(const Duration(days: 7));
    final logged = entries.where((entry) {
      final consumedAt = entry.consumedAt;
      return consumedAt != null &&
          !consumedAt.isBefore(start) &&
          !consumedAt.isAfter(end);
    }).toList();

    return WeeklyFoodInsights(
      loggedFoodCount: logged.length,
      withNutritionCount: logged
          .where((entry) => entry.nutrition != null)
          .length,
      calories: _sum(logged, (entry) => entry.nutrition?.calories),
      sugarGrams: _sum(logged, (entry) => entry.nutrition?.sugar),
      sodiumMilligrams: _sum(logged, (entry) => entry.nutrition?.sodium),
      fiberGrams: _sum(logged, (entry) => entry.nutrition?.fiber),
      proteinGrams: _sum(logged, (entry) => entry.nutrition?.protein),
    );
  }

  static double? _sum(
    List<UserChoice> entries,
    double? Function(UserChoice) readValue,
  ) {
    var found = false;
    var total = 0.0;
    for (final entry in entries) {
      final value = readValue(entry);
      final grams = entry.consumedGrams;
      if (value == null || grams == null || !grams.isFinite || grams <= 0) {
        continue;
      }
      total += value * grams / 100;
      found = true;
    }
    return found ? total : null;
  }
}
