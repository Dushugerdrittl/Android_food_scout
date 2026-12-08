import '../../models/product.dart';
import 'food_profile_assessment.dart';
import 'ingredient_insights.dart';
import 'health_score_calculator.dart';

/// Part 2: Decision support — compare two products to help users make smarter choices.
///
/// Generates a side-by-side analysis that shows health scores, risk levels, nutrition,
/// and a clear recommendation on which product is the better choice.
class ProductComparison {
  const ProductComparison._();

  static ProductComparisonResult compare(
    Product productA,
    Product productB, {
    List<String> selectedAllergens = const [],
    List<String> nutritionGoals = const [],
  }) {
    final scoreA = healthScoreCalculator.calculate(
      nutrition: productA.nutrition,
      ingredients: productA.ingredients,
    );
    final scoreB = healthScoreCalculator.calculate(
      nutrition: productB.nutrition,
      ingredients: productB.ingredients,
    );

    final insightA = IngredientInsights.analyze(productA.ingredients);
    final insightB = IngredientInsights.analyze(productB.ingredients);

    final comparableNutrition =
        productA.nutrition != null && productB.nutrition != null;
    final scoreAValue = comparableNutrition
        ? scoreA.overallScore?.toInt()
        : null;
    final scoreBValue = comparableNutrition
        ? scoreB.overallScore?.toInt()
        : null;
    final hasIngredientData =
        productA.ingredients?.isNotEmpty == true &&
        productB.ingredients?.isNotEmpty == true;
    final riskWinner = hasIngredientData
        ? _compareRisk(insightA.riskLevel, insightB.riskLevel)
        : 'tie';
    final scoreWinner = scoreAValue == null || scoreBValue == null
        ? 'tie'
        : scoreAValue > scoreBValue
        ? 'A'
        : scoreBValue > scoreAValue
        ? 'B'
        : 'tie';
    final overallWinner = scoreAValue == null || scoreBValue == null
        ? 'tie'
        : scoreWinner == 'tie'
        ? riskWinner
        : scoreWinner;

    final recommendation = _generateRecommendation(
      productA.name,
      productB.name,
      overallWinner,
      scoreAValue,
      scoreBValue,
    );

    return ProductComparisonResult(
      productAName: productA.name,
      productBName: productB.name,
      scoreA: scoreAValue,
      scoreB: scoreBValue,
      riskLevelA: insightA.riskLevel,
      riskLevelB: insightB.riskLevel,
      winner: overallWinner,
      recommendation: recommendation,
      detailedFindings: [
        ..._generateFindings(productA, productB, insightA, insightB),
        ..._profileFindings(productA, selectedAllergens, nutritionGoals),
        ..._profileFindings(productB, selectedAllergens, nutritionGoals),
      ],
    );
  }

  static String _compareRisk(String riskA, String riskB) {
    final rankA = _riskLevelRank(riskA);
    final rankB = _riskLevelRank(riskB);
    if (rankA == rankB) return 'tie';
    return rankA > rankB ? 'A' : 'B';
  }

  static int _riskLevelRank(String level) {
    return switch (level) {
      'low' => 3,
      'moderate' => 2,
      'high' => 1,
      _ => 0,
    };
  }

  static String _generateRecommendation(
    String nameA,
    String nameB,
    String winner,
    int? scoreA,
    int? scoreB,
  ) {
    if (winner == 'A') {
      final why = scoreA != null && scoreB != null && scoreA > scoreB
          ? '$nameA has the higher estimated nutrition score '
                '($scoreA vs $scoreB).'
          : '$nameA has a more favorable ingredient-heuristic category; '
                'this is not a safety rating.';
      return '$nameA scores more favorably in this comparison. $why';
    } else if (winner == 'B') {
      final why = scoreA != null && scoreB != null && scoreB > scoreA
          ? '$nameB has the higher estimated nutrition score '
                '($scoreB vs $scoreA).'
          : '$nameB has a more favorable ingredient-heuristic category; '
                'this is not a safety rating.';
      return '$nameB scores more favorably in this comparison. $why';
    } else {
      return 'No clear comparison is available from the reported data. '
          'Check both package labels and compare the values that are listed.';
    }
  }

  static List<String> _generateFindings(
    Product productA,
    Product productB,
    IngredientInsightSummary insightA,
    IngredientInsightSummary insightB,
  ) {
    final findings = <String>[];

    // Nutrition finding.
    if (productA.nutrition != null && productB.nutrition != null) {
      final nutA = productA.nutrition!;
      final nutB = productB.nutrition!;
      _addLowerNutrientFinding(
        findings,
        productA.name,
        productB.name,
        nutA.calories,
        nutB.calories,
        'calories',
      );
      _addLowerNutrientFinding(
        findings,
        productA.name,
        productB.name,
        nutA.sugar,
        nutB.sugar,
        'sugar',
      );
      _addLowerNutrientFinding(
        findings,
        productA.name,
        productB.name,
        nutA.sodium,
        nutB.sodium,
        'sodium',
      );
      if (nutA.fiber != null &&
          nutB.fiber != null &&
          nutA.fiber != nutB.fiber) {
        findings.add(
          '${nutA.fiber! > nutB.fiber! ? productA.name : productB.name} '
          'has more fibre per 100 g.',
        );
      }
      if (nutA.protein != null &&
          nutB.protein != null &&
          nutA.protein != nutB.protein) {
        findings.add(
          '${nutA.protein! > nutB.protein! ? productA.name : productB.name} '
          'has more protein per 100 g.',
        );
      }
    }

    // Ingredient finding.
    if (insightA.flags.isEmpty && insightB.flags.isNotEmpty) {
      findings.add(
        '${productA.name} has fewer heuristic warning markers in its '
        'listed ingredients.',
      );
    } else if (insightB.flags.isEmpty && insightA.flags.isNotEmpty) {
      findings.add(
        '${productB.name} has fewer heuristic warning markers in its '
        'listed ingredients.',
      );
    }

    // Risk count finding.
    if (insightA.flags.length < insightB.flags.length) {
      findings.add(
        '${productA.name} has fewer heuristic ingredient markers '
        '(${insightA.flags.length} vs ${insightB.flags.length}).',
      );
    } else if (insightB.flags.length < insightA.flags.length) {
      findings.add(
        '${productB.name} has fewer heuristic ingredient markers '
        '(${insightB.flags.length} vs ${insightA.flags.length}).',
      );
    }

    return findings;
  }

  static void _addLowerNutrientFinding(
    List<String> findings,
    String nameA,
    String nameB,
    double? valueA,
    double? valueB,
    String nutrient,
  ) {
    if (valueA == null || valueB == null || valueA == valueB) return;
    findings.add(
      '${valueA < valueB ? nameA : nameB} has less $nutrient per 100 g.',
    );
  }

  static List<String> _profileFindings(
    Product product,
    List<String> selectedAllergens,
    List<String> nutritionGoals,
  ) {
    if (selectedAllergens.isEmpty && nutritionGoals.isEmpty) {
      return const [];
    }

    final assessment = FoodProfileAssessment.evaluate(
      product: product,
      selectedAllergens: selectedAllergens,
      nutritionGoals: nutritionGoals,
    );
    final findings = <String>[];
    if (selectedAllergens.isNotEmpty) {
      if (!assessment.hasIngredientData) {
        findings.add(
          '${product.name}: allergen data is unavailable; check the package.',
        );
      } else if (assessment.matchedAllergens.isNotEmpty) {
        findings.add(
          '${product.name}: possible match for '
          '${assessment.matchedAllergens.join(', ')} in listed ingredients.',
        );
      } else if (assessment.hasUnspecifiedAllergen) {
        findings.add(
          '${product.name}: product data flags an allergen without naming it; '
          'check the package.',
        );
      } else {
        findings.add(
          '${product.name}: no selected allergens found in listed ingredients; '
          'this is not a safety guarantee.',
        );
      }
    }
    findings.addAll(
      assessment.goalObservations.map(
        (observation) => '${product.name} — $observation',
      ),
    );
    return findings;
  }
}

class ProductComparisonResult {
  const ProductComparisonResult({
    required this.productAName,
    required this.productBName,
    required this.scoreA,
    required this.scoreB,
    required this.riskLevelA,
    required this.riskLevelB,
    required this.winner,
    required this.recommendation,
    required this.detailedFindings,
  });

  final String productAName;
  final String productBName;
  final int? scoreA;
  final int? scoreB;
  final String riskLevelA;
  final String riskLevelB;
  final String winner; // 'A', 'B', or 'tie'
  final String recommendation;
  final List<String> detailedFindings;
}
