import '../../models/user_choice.dart';

/// Part 3: Generates personalized habit insights from user's choice history.
///
/// Analyzes patterns in the user's scans to provide actionable feedback
/// on their food literacy journey and encourage better choices.
class HabitInsights {
  const HabitInsights._();

  static HabitInsightsSummary analyze(List<UserChoice> allChoices) {
    final choices = allChoices
        .where((choice) => choice.consumedAt == null && choice.score != null)
        .toList();
    if (choices.isEmpty) {
      return const HabitInsightsSummary(
        streakDays: 0,
        totalScans: 0,
        averageScore: 0,
        trendText:
            'Start scanning products to build your food literacy journey.',
        achievements: [],
        nextTip: 'Scan your first product!',
        isImproving: false,
      );
    }

    final totalScans = choices.length;
    final averageScore =
        choices.fold<int>(0, (sum, c) => sum + c.score!) / totalScans;
    final recentAvg = _averageScoreInDays(choices, 7);
    final allTimeAvg = averageScore;
    final isImproving = recentAvg > allTimeAvg;
    final lowRiskCount = choices.where((c) => c.riskLevel == 'low').length;
    final highRiskCount = choices.where((c) => c.riskLevel == 'high').length;

    // Calculate streak (consecutive days with scans).
    final streakDays = _calculateStreak(choices);

    // Build achievements based on scan history.
    final achievements = <String>[];
    if (totalScans >= 5) {
      achievements.add('👁️ Food Scout: Scanned 5+ products');
    }
    if (totalScans >= 20) {
      achievements.add('🔍 Ingredient Detective: Scanned 20+ products');
    }
    if (lowRiskCount >= 5) {
      achievements.add('✅ Healthy Choices: 5+ low-risk products');
    }
    if (averageScore >= 70) {
      achievements.add('⭐ High Standards: Avg score ≥70');
    }
    if (isImproving) {
      achievements.add('📈 On the Rise: Improving over time');
    }

    // Generate trend text.
    final trendText = _generateTrendText(
      totalScans,
      averageScore,
      lowRiskCount,
      highRiskCount,
      isImproving,
    );

    // Generate next tip.
    final nextTip = _generateNextTip(
      isImproving,
      lowRiskCount,
      highRiskCount,
      averageScore,
      choices.take(5).toList(),
    );

    return HabitInsightsSummary(
      streakDays: streakDays,
      totalScans: totalScans,
      averageScore: averageScore.toInt(),
      trendText: trendText,
      achievements: achievements,
      nextTip: nextTip,
      isImproving: isImproving,
    );
  }

  static int _calculateStreak(List<UserChoice> choices) {
    if (choices.isEmpty) return 0;
    int streak = 1;
    DateTime lastDate = choices.first.scannedAt;
    for (int i = 1; i < choices.length; i++) {
      final currentDate = choices[i].scannedAt;
      final daysDiff = lastDate.difference(currentDate).inDays;
      if (daysDiff <= 1) {
        streak++;
        lastDate = currentDate;
      } else {
        break;
      }
    }
    return streak;
  }

  static double _averageScoreInDays(List<UserChoice> choices, int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final filtered = choices.where((c) => c.scannedAt.isAfter(cutoff)).toList();
    if (filtered.isEmpty) return 0;
    return filtered.fold<int>(0, (sum, c) => sum + c.score!) / filtered.length;
  }

  static String _generateTrendText(
    int totalScans,
    double avgScore,
    int lowRiskCount,
    int highRiskCount,
    bool isImproving,
  ) {
    if (totalScans < 5) {
      return 'You\'re starting your food literacy journey. Keep scanning!';
    }

    if (isImproving) {
      return 'Great! Your recent choices are healthier than before.';
    }

    if (lowRiskCount > highRiskCount) {
      return 'You\'re making mostly clean ingredient choices — keep it up!';
    }

    if (avgScore >= 70) {
      return 'Your average health score is solid. Look for ways to boost it further.';
    }

    return 'You\'ve scanned $totalScans products. Consider focusing on lower-risk options.';
  }

  static String _generateNextTip(
    bool isImproving,
    int lowRiskCount,
    int highRiskCount,
    double avgScore,
    List<UserChoice> recentChoices,
  ) {
    if (isImproving) {
      return 'You\'re on the right track! Keep comparing products before buying.';
    }

    if (lowRiskCount < highRiskCount) {
      return 'Try scanning whole-food alternatives to products with high-risk ingredients.';
    }

    if (avgScore < 50) {
      return 'Focus on reading ingredient lists—many products have hidden sugars or sodium.';
    }

    if (recentChoices.isNotEmpty) {
      final lastChoice = recentChoices.first;
      if (lastChoice.riskLevel == 'high') {
        return 'Your last scan was a high-risk product. Next time, compare with alternatives.';
      }
    }

    return 'Use the comparison feature to find better alternatives for your favorite products.';
  }
}

class HabitInsightsSummary {
  const HabitInsightsSummary({
    required this.streakDays,
    required this.totalScans,
    required this.averageScore,
    required this.trendText,
    required this.achievements,
    required this.nextTip,
    required this.isImproving,
  });

  final int streakDays;
  final int totalScans;
  final int averageScore;
  final String trendText;
  final List<String> achievements;
  final String nextTip;
  final bool isImproving;
}
