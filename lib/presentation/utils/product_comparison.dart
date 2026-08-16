import '../../models/product.dart';
import 'ingredient_insights.dart';
import 'health_score_calculator.dart';

/// Part 2: Decision support — compare two products to help users make smarter choices.
///
/// Generates a side-by-side analysis that shows health scores, risk levels, nutrition,
/// and a clear recommendation on which product is the better choice.
class ProductComparison {
  const ProductComparison._();

  static ProductComparisonResult compare(Product productA, Product productB) {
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

    // Determine winner based on health score and ingredient risk.
    final scoreAValue = scoreA.overallScore?.toInt() ?? 50;
    final scoreBValue = scoreB.overallScore?.toInt() ?? 50;
    final scoreWinner = scoreAValue > scoreBValue ? 'A' : (scoreBValue > scoreAValue ? 'B' : 'tie');
    final riskWinner = _riskLevelRank(insightA.riskLevel) > _riskLevelRank(insightB.riskLevel) ? 'B' : 'A';

    // Weight: score (60%) + risk (40%).
    final overallWinner = scoreWinner == riskWinner
        ? scoreWinner
        : (scoreWinner == 'tie' ? riskWinner : scoreWinner);

    final recommendation = _generateRecommendation(
      productA.name,
      productB.name,
      overallWinner,
      scoreAValue,
      scoreBValue,
      insightA,
      insightB,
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
      detailedFindings: _generateFindings(productA, productB, insightA, insightB),
    );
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
    int scoreA,
    int scoreB,
    IngredientInsightSummary insightA,
    IngredientInsightSummary insightB,
  ) {
    if (winner == 'A') {
      final why = scoreA > scoreB
          ? '$nameA has a better nutritional profile (score: $scoreA vs $scoreB).'
          : 'Despite similar scores, $nameA has fewer risk ingredients.';
      return '$nameA is the smarter choice. $why';
    } else if (winner == 'B') {
      final why = scoreB > scoreA
          ? '$nameB has a better nutritional profile (score: $scoreB vs $scoreA).'
          : 'Despite similar scores, $nameB has fewer risk ingredients.';
      return '$nameB is the smarter choice. $why';
    } else {
      return 'Both products are roughly equal. Choose based on taste and availability.';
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
      final calA = nutA.calories ?? 0;
      final calB = nutB.calories ?? 0;
      if (calA > 0 && calB > 0 && calA < calB) {
        findings.add('${productA.name} is lower in calories.');
      } else if (calB > 0 && calA > 0 && calB < calA) {
        findings.add('${productB.name} is lower in calories.');
      }
    }

    // Ingredient finding.
    if (insightA.flags.isEmpty && insightB.flags.isNotEmpty) {
      findings.add('${productA.name} has cleaner ingredients with no major warnings.');
    } else if (insightB.flags.isEmpty && insightA.flags.isNotEmpty) {
      findings.add('${productB.name} has cleaner ingredients with no major warnings.');
    }

    // Risk count finding.
    if (insightA.flags.length < insightB.flags.length) {
      findings.add('${productA.name} has fewer risk ingredients (${insightA.flags.length} vs ${insightB.flags.length}).');
    } else if (insightB.flags.length < insightA.flags.length) {
      findings.add('${productB.name} has fewer risk ingredients (${insightB.flags.length} vs ${insightA.flags.length}).');
    }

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
  final int scoreA;
  final int scoreB;
  final String riskLevelA;
  final String riskLevelB;
  final String winner; // 'A', 'B', or 'tie'
  final String recommendation;
  final List<String> detailedFindings;
}
