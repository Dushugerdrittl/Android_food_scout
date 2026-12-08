import '../../models/nutrition.dart';

abstract final class NutritionPortion {
  NutritionPortion._();

  static double? servingGrams(String? servingSize) {
    if (servingSize == null) return null;
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g)\b',
      caseSensitive: false,
    ).firstMatch(servingSize);
    if (match == null) return null;

    final amount = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (amount == null || !amount.isFinite || amount <= 0) return null;
    return match.group(2)!.toLowerCase() == 'kg' ? amount * 1000 : amount;
  }

  static Nutrition forGrams(Nutrition nutrition, double grams) {
    if (!grams.isFinite || grams < 0) {
      throw ArgumentError.value(
        grams,
        'grams',
        'Must be a non-negative amount.',
      );
    }

    final scale = grams / 100;
    return nutrition.copyWith(
      calories: _scale(nutrition.calories, scale),
      protein: _scale(nutrition.protein, scale),
      fat: _scale(nutrition.fat, scale),
      saturatedFat: _scale(nutrition.saturatedFat, scale),
      carbohydrates: _scale(nutrition.carbohydrates, scale),
      sugar: _scale(nutrition.sugar, scale),
      fiber: _scale(nutrition.fiber, scale),
      sodium: _scale(nutrition.sodium, scale),
      servingSize: '${_format(grams)} g',
    );
  }

  static double? _scale(double? value, double factor) =>
      value == null ? null : value * factor;

  static String _format(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}
