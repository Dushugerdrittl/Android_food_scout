import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/weekly_streak.dart';
import 'user_preferences_provider.dart';

class StreakEnabledNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(userPreferencesProvider).valueOrNull?.streakEnabled ?? false;

  Future<void> set(bool value) =>
      ref.read(userPreferencesProvider.notifier).setStreakEnabled(value);
}

class StreakNotifier extends Notifier<int> {
  @override
  int build() {
    final preferences = ref.watch(userPreferencesProvider).valueOrNull;
    if (preferences == null) return 0;
    return currentWeeklyStreak(
      count: preferences.streakCount,
      lastActiveWeekStartMillis: preferences.streakWeekStart,
      now: DateTime.now().toUtc(),
    );
  }

  Future<void> increment() =>
      ref.read(userPreferencesProvider.notifier).incrementStreak();
}

final streakEnabledProvider = NotifierProvider<StreakEnabledNotifier, bool>(
  StreakEnabledNotifier.new,
);

final streakProvider = NotifierProvider<StreakNotifier, int>(
  StreakNotifier.new,
);
