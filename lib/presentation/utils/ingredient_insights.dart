import '../../models/ingredient.dart';

/// Consumer-friendly ingredient evaluation used in Part 1.
///
/// Converts raw ingredient names into a simple "what this means" summary so
/// users can understand a product without needing nutrition-science expertise.
class IngredientInsights {
  const IngredientInsights._();

  static IngredientInsightSummary analyze(List<Ingredient>? ingredients) {
    final list = ingredients ?? const <Ingredient>[];
    if (list.isEmpty) {
      return const IngredientInsightSummary(
        riskLevel: 'unknown',
        summary: 'No ingredient list available yet.',
        flags: [],
        explanations: ['Add the ingredient list to get a clearer health read.'],
      );
    }

    final normalized = list.map((ingredient) => ingredient.name.toLowerCase()).toList();
    final flags = <IngredientRiskFlag>[];
    final explanations = <String>[];

    if (_containsAny(normalized, ['sugar', 'glucose', 'maltodextrin', 'fructose', 'corn syrup', 'honey'])) {
      flags.add(const IngredientRiskFlag(
        label: 'Added sugar',
        severity: 'high',
        detail: 'This product contains added sugar or sweeteners.',
      ));
      explanations.add('Added sugar can raise calorie intake and may increase cravings and blood sugar swings.');
    }

    final hasSeaSalt = normalized.any((name) => name.contains('sea salt'));
    if (!hasSeaSalt && _containsAny(normalized, ['salt', 'sodium', 'soda', 'sodium bicarbonate'])) {
      flags.add(const IngredientRiskFlag(
        label: 'Salt / sodium',
        severity: 'medium',
        detail: 'This product includes salt or sodium-based ingredients.',
      ));
      explanations.add('High sodium intake can contribute to high blood pressure over time.');
    }

    final hasGoodOil = _containsAny(normalized, ['sunflower oil', 'olive oil', 'coconut oil', 'avocado oil']);
    final hasProcessedOil = _containsAny(normalized, ['palm oil', 'vegetable oil', 'hydrogenated oil']);
    if (!hasGoodOil && (normalized.any((name) => name.contains(' oil')) || hasProcessedOil)) {
      flags.add(const IngredientRiskFlag(
        label: 'Fats to watch',
        severity: 'medium',
        detail: 'Some fats here may be less balanced if the product is highly processed.',
      ));
      explanations.add('A moderate amount of fat is normal, but processing and refined oils can reduce nutritional quality.');
    }

    final lowerRiskKeywords = [
      'whole wheat',
      'oats',
      'lentils',
      'brown rice',
      'beans',
      'fruit',
      'vegetable',
      'milk',
      'yogurt',
      'nuts',
      'seed',
      'sunflower oil',
      'olive oil',
      'sea salt',
    ];
    final lowerRiskMatches = normalized.where((name) => lowerRiskKeywords.any((keyword) => name.contains(keyword))).length;

    final riskLevel = flags.isEmpty
        ? (lowerRiskMatches >= 2 ? 'low' : 'moderate')
        : (flags.any((flag) => flag.severity == 'high') ? 'high' : 'moderate');

    final summary = switch (riskLevel) {
      'high' => 'This product has high-risk ingredients that deserve caution before eating it regularly.',
      'moderate' => 'This product is mixed — some ingredients are familiar, but a few may deserve caution.',
      'low' => 'This is mostly made from familiar, whole-food ingredients.',
      _ => 'Ingredient profile is still being assessed.',
    };

    return IngredientInsightSummary(
      riskLevel: riskLevel,
      summary: summary,
      flags: flags,
      explanations: explanations,
    );
  }

  static bool _containsAny(List<String> values, List<String> tokens) {
    final lowerTokens = tokens.map((token) => token.toLowerCase()).toList();
    return values.any((value) => lowerTokens.any((token) => value.contains(token)));
  }
}

class IngredientInsightSummary {
  const IngredientInsightSummary({
    required this.riskLevel,
    required this.summary,
    required this.flags,
    required this.explanations,
  });

  final String riskLevel;
  final String summary;
  final List<IngredientRiskFlag> flags;
  final List<String> explanations;
}

class IngredientRiskFlag {
  const IngredientRiskFlag({
    required this.label,
    required this.severity,
    required this.detail,
  });

  final String label;
  final String severity;
  final String detail;
}
