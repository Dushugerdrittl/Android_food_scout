import '../../models/health_score.dart';
import '../../models/ingredient.dart';
import '../../models/nutrition.dart';

/// Deterministic, rule-based health assessment for a scanned product.
///
/// Scores the product on its label nutrition facts (per 100 g / 100 ml) using
/// WHO / FSSAI guidance thresholds, and produces consumer-friendly positives,
/// warnings and recommendations. When no nutrition panel is available the
/// ingredient list length is used as a light proxy for processing; with no
/// data at all the score is `null` (unknown).
///
/// This is a heuristic for consumer education — never medical advice.
class HealthScoreCalculator {
  const HealthScoreCalculator();

  HealthScore calculate({
    required Nutrition? nutrition,
    List<Ingredient>? ingredients,
  }) {
    final positives = <String>[];
    final warnings = <String>[];
    final recommendations = <String>[];

    final n = nutrition;
    if (n == null) {
      return _scoreWithoutNutrition(ingredients);
    }

    var score = 50.0;

    // ── Sugar (per 100 g) ──────────────────────────────────────────────
    final sugar = n.sugar;
    if (sugar != null) {
      if (sugar > 22.5) {
        warnings.add('Very high sugar (${_formatGrams(sugar)} per 100 g).');
        score -= 20;
      } else if (sugar > 5) {
        warnings.add('High sugar (${_formatGrams(sugar)} per 100 g).');
        score -= 10;
      } else {
        positives.add('Low sugar (${_formatGrams(sugar)} per 100 g).');
        score += 6;
      }
    }

    // ── Sodium (mg per 100 g) ──────────────────────────────────────────
    final sodium = n.sodium;
    if (sodium != null) {
      if (sodium > 600) {
        warnings.add('Very high sodium (${sodium.round()} mg per 100 g).');
        score -= 20;
      } else if (sodium > 120) {
        warnings.add('High sodium (${sodium.round()} mg per 100 g).');
        score -= 10;
      } else {
        positives.add('Low sodium (${sodium.round()} mg per 100 g).');
        score += 6;
      }
    }

    // ── Total fat ──────────────────────────────────────────────────────
    final fat = n.fat;
    if (fat != null) {
      if (fat > 17.5) {
        warnings.add('High total fat (${_formatGrams(fat)} per 100 g).');
        score -= 12;
      } else if (fat > 3) {
        warnings.add('Moderate fat content (${_formatGrams(fat)} per 100 g).');
        score -= 6;
      } else {
        positives.add('Low in fat (${_formatGrams(fat)} per 100 g).');
        score += 5;
      }
    }

    // ── Saturated fat ──────────────────────────────────────────────────
    final satFat = n.saturatedFat;
    if (satFat != null) {
      if (satFat > 5) {
        warnings.add('High saturated fat (${_formatGrams(satFat)} per 100 g).');
        score -= 12;
      } else if (satFat > 1.5) {
        score -= 5;
      } else {
        positives.add('Low saturated fat (${_formatGrams(satFat)} per 100 g).');
        score += 4;
      }
    }

    // ── Calories ───────────────────────────────────────────────────────
    final calories = n.calories;
    if (calories != null) {
      if (calories > 400) {
        warnings.add('Energy-dense (${calories.round()} kcal per 100 g).');
        score -= 6;
      } else if (calories > 275) {
        score -= 3;
      }
    }

    // ── Fibre (a positive) ─────────────────────────────────────────────
    final fiber = n.fiber;
    if (fiber != null) {
      if (fiber >= 6) {
        positives.add('Excellent source of fibre (${_formatGrams(fiber)} per 100 g).');
        score += 12;
      } else if (fiber >= 3) {
        positives.add('Good source of fibre (${_formatGrams(fiber)} per 100 g).');
        score += 6;
      }
    }

    // ── Protein ────────────────────────────────────────────────────────
    final protein = n.protein;
    if (protein != null) {
      if (protein >= 12) {
        positives.add('High protein (${_formatGrams(protein)} per 100 g).');
        score += 8;
      } else if (protein >= 8) {
        positives.add('Decent protein content (${_formatGrams(protein)} per 100 g).');
        score += 4;
      }
    }

    // ── Recommendations from the most severe warnings ───────────────────
    if (warnings.any((w) => w.contains('sugar'))) {
      recommendations.add('Limit added sugar — check for hidden names like '
          'maltodextrin, glucose syrup and fruit concentrates.');
    }
    if (warnings.any((w) => w.contains('sodium'))) {
      recommendations.add('Watch your salt intake — one serving can carry '
          'a large share of the daily sodium limit.');
    }
    if (warnings.any((w) => w.contains('saturated fat'))) {
      recommendations.add('Consider a product with lower saturated fat for '
          'everyday consumption.');
    }
    if (warnings.isNotEmpty && recommendations.isEmpty) {
      recommendations.add('Consume in moderation and compare with '
          'healthier alternatives.');
    }
    if (positives.isNotEmpty && warnings.isEmpty) {
      recommendations.add('A balanced choice — pair it with vegetables and '
          'whole foods.');
    }
    if (recommendations.isEmpty) {
      recommendations.add('Enjoy as part of a varied, balanced diet.');
    }

    final finalScore = score.round().clamp(0, 100);
    return HealthScore(
      overallScore: finalScore,
      positives: positives,
      warnings: warnings,
      recommendations: recommendations,
    );
  }

  /// Fallback when no nutrition panel is available — uses the ingredient
  /// list length as a light proxy for processing.
  HealthScore _scoreWithoutNutrition(List<Ingredient>? ingredients) {
    final hasIngredients = ingredients != null && ingredients.isNotEmpty;
    if (!hasIngredients) {
      return const HealthScore(
        overallScore: null,
        warnings: ['No nutrition information available for this product.'],
        recommendations: ['Check the label for the nutrition facts panel.'],
      );
    }
    if (ingredients.length >= 8) {
      return const HealthScore(
        overallScore: 42,
        warnings: [
          'Long ingredient list — this product is likely highly processed.',
        ],
        recommendations: ['Prefer products with fewer, recognisable ingredients.'],
      );
    }
    if (ingredients.length >= 5) {
      return HealthScore(
        overallScore: 58,
        warnings: [
          'Moderately long ingredient list (${ingredients.length} items).',
        ],
      );
    }
    return HealthScore(
      overallScore: 68,
      positives: ['Short, recognisable ingredient list (${ingredients.length} items).'],
    );
  }

  /// Formats a gram value with one decimal only when needed.
  String _formatGrams(double grams) {
    if (grams == grams.roundToDouble()) {
      return '${grams.round()} g';
    }
    return '${grams.toStringAsFixed(1)} g';
  }
}

/// Singleton default calculator.
const healthScoreCalculator = HealthScoreCalculator();
