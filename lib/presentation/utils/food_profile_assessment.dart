import '../../models/product.dart';

const foodProfileAllergenLabels = <String, String>{
  'peanut': 'Peanuts',
  'treeNut': 'Tree nuts',
  'dairy': 'Milk and dairy',
  'egg': 'Egg',
  'gluten': 'Wheat and gluten',
  'soy': 'Soy',
  'fish': 'Fish',
  'shellfish': 'Crustacean shellfish',
  'sesame': 'Sesame',
};

const foodProfileNutritionGoalLabels = <String, String>{
  'lowerSugar': 'Pay attention to sugar',
  'lowerSodium': 'Pay attention to sodium',
  'moreFiber': 'Look for more fibre',
  'moreProtein': 'Look for more protein',
};

const _allergenMarkers = <String, List<String>>{
  'peanut': ['peanut', 'groundnut'],
  'treeNut': [
    'almond',
    'cashew',
    'walnut',
    'hazelnut',
    'pecan',
    'pistachio',
    'macadamia',
    'pinenut',
  ],
  'dairy': [
    'milk',
    'whey',
    'casein',
    'lactose',
    'butter',
    'ghee',
    'cheese',
    'cream',
    'yogurt',
    'yoghurt',
  ],
  'egg': ['egg', 'albumen'],
  'gluten': ['wheat', 'barley', 'rye', 'malt', 'gluten', 'triticale'],
  'soy': ['soy', 'soya'],
  'fish': ['fish', 'anchovy', 'tuna', 'salmon', 'cod', 'sardine'],
  'shellfish': ['shrimp', 'prawn', 'crab', 'lobster', 'shellfish'],
  'sesame': ['sesame', 'tahini'],
};

class FoodProfileAssessment {
  const FoodProfileAssessment({
    required this.hasIngredientData,
    required this.hasUnspecifiedAllergen,
    required this.matchedAllergens,
    required this.goalObservations,
  });

  final bool hasIngredientData;
  final bool hasUnspecifiedAllergen;
  final List<String> matchedAllergens;
  final List<String> goalObservations;

  factory FoodProfileAssessment.evaluate({
    required Product product,
    required List<String> selectedAllergens,
    required List<String> nutritionGoals,
  }) {
    final ingredients = product.ingredients;
    final hasIngredientData = ingredients?.isNotEmpty == true;
    final hasUnspecifiedAllergen =
        ingredients?.any((ingredient) => ingredient.isAllergen) == true;
    final ingredientText = hasIngredientData
        ? ingredients!
              .expand((ingredient) => [ingredient.name, ...?ingredient.aliases])
              .join(' ')
              .toLowerCase()
        : '';
    final matchedAllergens = <String>[];
    for (final allergen in selectedAllergens) {
      final markers = _allergenMarkers[allergen];
      if (markers != null &&
          markers.any((marker) => _containsTerm(ingredientText, marker))) {
        final label = foodProfileAllergenLabels[allergen];
        if (label != null) matchedAllergens.add(label);
      }
    }

    final nutrition = product.nutrition;
    final goalValues = <String, String?>{
      'lowerSugar': _formatGrams(nutrition?.sugar),
      'lowerSodium': _formatMilligrams(nutrition?.sodium),
      'moreFiber': _formatGrams(nutrition?.fiber),
      'moreProtein': _formatGrams(nutrition?.protein),
    };
    final goalNutrients = <String, String>{
      'lowerSugar': 'Sugar',
      'lowerSodium': 'Sodium',
      'moreFiber': 'Fibre',
      'moreProtein': 'Protein',
    };
    final basis = nutrition?.servingSize?.trim().isNotEmpty == true
        ? 'per 100 g (package serving: ${nutrition!.servingSize})'
        : 'per 100 g';
    final goalObservations = <String>[];
    for (final goal in nutritionGoals) {
      final label = goalNutrients[goal];
      if (label == null) continue;
      final value = goalValues[goal];
      goalObservations.add(
        value == null ? '$label: not listed.' : '$label: $value $basis.',
      );
    }

    return FoodProfileAssessment(
      hasIngredientData: hasIngredientData,
      hasUnspecifiedAllergen: hasUnspecifiedAllergen,
      matchedAllergens: matchedAllergens,
      goalObservations: goalObservations,
    );
  }

  static bool _containsTerm(String text, String term) {
    return RegExp(
      '(^|[^a-z0-9])${RegExp.escape(term)}(\$|[^a-z0-9])',
    ).hasMatch(text);
  }

  static String? _formatGrams(double? value) {
    if (value == null) return null;
    return '${_formatNumber(value)} g';
  }

  static String? _formatMilligrams(double? value) {
    if (value == null) return null;
    return '${_formatNumber(value)} mg';
  }

  static String _formatNumber(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}
