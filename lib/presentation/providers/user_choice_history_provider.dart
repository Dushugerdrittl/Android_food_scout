import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/user_choice.dart';

/// Part 3: Manages the user's scan/choice history for habit tracking.
///
/// Records each product scan with score and risk level so we can later
/// analyze patterns and provide personalized progress insights.
///
/// Note: This provider handles local state. Firebase sync is handled by
/// [choiceHistoryServiceProvider] which syncs automatically when recordChoice is called.
final userChoiceHistoryProvider =
    StateNotifierProvider<UserChoiceHistoryNotifier, List<UserChoice>>((ref) {
  return UserChoiceHistoryNotifier();
});

class UserChoiceHistoryNotifier extends StateNotifier<List<UserChoice>> {
  UserChoiceHistoryNotifier() : super([]);

  /// Record a new product choice (call this and then sync via the service).
  void recordChoice({
    required String id,
    required String productName,
    required int score,
    required String riskLevel,
    String? notes,
  }) {
    final choice = UserChoice(
      id: id,
      productName: productName,
      score: score,
      riskLevel: riskLevel,
      scannedAt: DateTime.now(),
      notes: notes,
    );
    state = [choice, ...state];
  }

  /// Get the last N choices.
  List<UserChoice> getRecent(int count) {
    return state.take(count).toList();
  }

  /// Calculate average score over all choices.
  double averageScore() {
    if (state.isEmpty) return 0;
    return state.fold<int>(0, (sum, choice) => sum + choice.score) / state.length;
  }

  /// Calculate average score for choices in the last N days.
  double averageScoreInDays(int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final filtered = state.where((choice) => choice.scannedAt.isAfter(cutoff)).toList();
    if (filtered.isEmpty) return 0;
    return filtered.fold<int>(0, (sum, choice) => sum + choice.score) / filtered.length;
  }

  /// Count of low-risk choices.
  int countLowRisk() {
    return state.where((c) => c.riskLevel == 'low').length;
  }

  /// Count of high-risk choices.
  int countHighRisk() {
    return state.where((c) => c.riskLevel == 'high').length;
  }

  /// Get the most common risk level in recent choices.
  String mostCommonRiskLevel() {
    if (state.isEmpty) return 'unknown';
    final recentRisks = state.take(10).map((c) => c.riskLevel).toList();
    final lowCount = recentRisks.where((r) => r == 'low').length;
    final moderateCount = recentRisks.where((r) => r == 'moderate').length;
    final highCount = recentRisks.where((r) => r == 'high').length;

    if (lowCount >= moderateCount && lowCount >= highCount) return 'low';
    if (highCount >= moderateCount) return 'high';
    return 'moderate';
  }

  /// Check if the user is improving (recent avg > all-time avg).
  bool isImproving() {
    if (state.length < 5) return false;
    final allTimeAvg = averageScore();
    final recentAvg = averageScoreInDays(7);
    return recentAvg > allTimeAvg;
  }

  /// Load choices from a list (for syncing from cloud or offline storage).
  void loadChoices(List<UserChoice> choices) {
    state = choices;
  }

  /// Clear all choices (e.g., on logout).
  void clearChoices() {
    state = [];
  }
}
