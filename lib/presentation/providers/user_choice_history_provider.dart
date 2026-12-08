import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/product.dart';
import '../../models/user_choice.dart';
import '../../services/cache/offline_cache_providers.dart';
import '../providers/auth_providers.dart';
import '../providers/choice_history_service_provider.dart';
import '../providers/sync_queue_provider.dart';

/// Part 3: Manages the user's scan/choice history for habit tracking.
///
/// Records each product scan with score and risk level so we can later
/// analyze patterns and provide personalized progress insights.
///
/// Offline-first: choices are saved to Hive immediately, then synced to
/// Firestore in the background. For authenticated users, cloud choices
/// are merged with local pending choices.
final userChoiceHistoryProvider =
    AsyncNotifierProvider<UserChoiceHistoryNotifier, List<UserChoice>>(
      UserChoiceHistoryNotifier.new,
    );

/// Streams cloud choices for the active Firebase identity.
final userChoiceHistoryCloudProvider = StreamProvider<List<UserChoice>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || !user.hasCloudIdentity) {
    return Stream.value(const <UserChoice>[]);
  }

  return ref
      .read(choiceHistoryServiceProvider)
      .watchUserChoices()
      .map(
        (result) => switch (result) {
          Success(:final value) => value,
          Failure(:final error) => throw error,
        },
      );
});

class UserChoiceHistoryNotifier extends AsyncNotifier<List<UserChoice>> {
  @override
  Future<List<UserChoice>> build() async {
    final user = ref.watch(authStateProvider).valueOrNull;
    final cloudState = user?.hasCloudIdentity == true
        ? ref.watch(userChoiceHistoryCloudProvider)
        : null;
    final localResult = await ref
        .read(userChoiceStoreProvider)
        .recent(
          ownerUid: user?.uid ?? '',
          includeUnowned: user?.hasCloudIdentity != true,
        );
    final localChoices = switch (localResult) {
      Success(:final value) => value,
      Failure(:final error) => throw error,
    };

    if (user?.hasCloudIdentity == true) {
      final currentCloudState = cloudState!;
      if (currentCloudState.hasError && localChoices.isEmpty) {
        throw currentCloudState.error!;
      }
      final cloudChoices =
          currentCloudState.valueOrNull ?? const <UserChoice>[];
      final pendingResult = await ref
          .read(userChoiceStoreProvider)
          .pendingSync(ownerUid: user!.uid);
      final pendingChoices = switch (pendingResult) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };

      final merged = <String, UserChoice>{
        for (final choice in cloudChoices) choice.id: choice,
        for (final choice in pendingChoices) choice.id: choice,
      };
      return merged.values.toList()
        ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
    }

    return localChoices;
  }

  /// Record a new product choice (saves to Hive, syncs to cloud if authenticated).
  Future<void> recordChoice({
    required String id,
    required String productName,
    required int score,
    required String riskLevel,
    String? notes,
  }) async {
    final user = ref.read(authStateProvider).valueOrNull;
    final choice = UserChoice(
      id: id,
      productName: productName,
      score: score,
      riskLevel: riskLevel,
      scannedAt: DateTime.now(),
      notes: notes,
    );

    // 1. Save to local Hive immediately (offline-first)
    final saveResult = await ref
        .read(userChoiceStoreProvider)
        .save(choice, ownerUid: user?.uid ?? '');
    switch (saveResult) {
      case Success():
        break;
      case Failure(:final error):
        throw error;
    }

    state = AsyncData([choice, ...?state.valueOrNull]);
    if (user?.hasCloudIdentity == true) {
      unawaited(ref.read(syncQueueServiceProvider.notifier).syncNow());
    }
  }

  /// Records a user-confirmed food entry for weekly nutrition insights.
  ///
  /// Scanning alone never creates a consumption record.
  Future<void> recordFoodConsumed({
    required Product product,
    required double grams,
  }) async {
    if (!grams.isFinite || grams <= 0) {
      throw ArgumentError.value(grams, 'grams', 'Must be a positive amount.');
    }

    final user = ref.read(authStateProvider).valueOrNull;
    final now = DateTime.now().toUtc();
    final entry = UserChoice(
      id: 'food_${product.barcode}_${now.microsecondsSinceEpoch}',
      productName: product.name,
      score: null,
      riskLevel: null,
      scannedAt: now,
      consumedAt: now,
      consumedGrams: grams,
      nutrition: product.nutrition,
    );

    final result = await ref
        .read(userChoiceStoreProvider)
        .save(entry, ownerUid: user?.uid ?? '');
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        throw error;
    }

    state = AsyncData([entry, ...?state.valueOrNull]);
    if (user?.hasCloudIdentity == true) {
      unawaited(ref.read(syncQueueServiceProvider.notifier).syncNow());
    }
  }

  /// Get the last N choices.
  List<UserChoice> getRecent(int count) {
    return _scanChoices.take(count).toList();
  }

  /// Calculate average score over all choices.
  double averageScore() {
    final scores = _scanChoices.map((choice) => choice.score).whereType<int>();
    final values = scores.toList();
    if (values.isEmpty) return 0;
    return values.reduce((sum, score) => sum + score) / values.length;
  }

  /// Calculate average score for choices in the last N days.
  double averageScoreInDays(int days) {
    final choices = _scanChoices;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final filtered = choices
        .where(
          (choice) => choice.scannedAt.isAfter(cutoff) && choice.score != null,
        )
        .toList();
    if (filtered.isEmpty) return 0;
    return filtered.fold<int>(0, (sum, choice) => sum + choice.score!) /
        filtered.length;
  }

  /// Count of low-risk choices.
  int countLowRisk() {
    return _scanChoices.where((c) => c.riskLevel == 'low').length;
  }

  /// Count of high-risk choices.
  int countHighRisk() {
    return _scanChoices.where((c) => c.riskLevel == 'high').length;
  }

  /// Get the most common risk level in recent choices.
  String mostCommonRiskLevel() {
    final choices = _scanChoices;
    if (choices.isEmpty) return 'unknown';
    final recentRisks = choices
        .take(10)
        .map((c) => c.riskLevel ?? 'unknown')
        .toList();
    final lowCount = recentRisks.where((r) => r == 'low').length;
    final moderateCount = recentRisks.where((r) => r == 'moderate').length;
    final highCount = recentRisks.where((r) => r == 'high').length;

    if (lowCount >= moderateCount && lowCount >= highCount) return 'low';
    if (highCount >= moderateCount) return 'high';
    return 'moderate';
  }

  /// Check if the user is improving (recent avg > all-time avg).
  bool isImproving() {
    final choices = _scanChoices;
    if (choices.length < 5) return false;
    final allTimeAvg = averageScore();
    final recentAvg = averageScoreInDays(7);
    return recentAvg > allTimeAvg;
  }

  /// Clear all local choices (e.g., on logout).
  Future<void> clearChoices() async {
    await ref.read(userChoiceStoreProvider).clear();
    state = AsyncData([]);
  }

  List<UserChoice> get _scanChoices => [
    for (final choice in state.valueOrNull ?? const <UserChoice>[])
      if (choice.consumedAt == null) choice,
  ];
}
