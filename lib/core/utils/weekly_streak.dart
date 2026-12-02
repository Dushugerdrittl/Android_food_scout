class WeeklyStreakProgress {
  const WeeklyStreakProgress({
    required this.count,
    required this.weekStartMillis,
  });

  final int count;
  final int weekStartMillis;
}

DateTime weekStartUtc(DateTime date) {
  final utcDate = date.toUtc();
  final utc = DateTime.utc(utcDate.year, utcDate.month, utcDate.day);
  final daysFromMonday = (utc.weekday - DateTime.monday) % 7;
  return utc.subtract(Duration(days: daysFromMonday));
}

int currentWeeklyStreak({
  required int count,
  required int? lastActiveWeekStartMillis,
  required DateTime now,
}) {
  if (count <= 0 || lastActiveWeekStartMillis == null) return 0;
  final currentStart = weekStartUtc(now).millisecondsSinceEpoch;
  final elapsed = currentStart - lastActiveWeekStartMillis;
  if (elapsed < 0 || elapsed > const Duration(days: 7).inMilliseconds) {
    return 0;
  }
  return count;
}

WeeklyStreakProgress recordWeeklyActivity({
  required int count,
  required int? lastActiveWeekStartMillis,
  required DateTime now,
}) {
  final currentStart = weekStartUtc(now).millisecondsSinceEpoch;
  final elapsed = lastActiveWeekStartMillis == null
      ? null
      : currentStart - lastActiveWeekStartMillis;
  final nextCount = elapsed == 0
      ? count > 0
            ? count
            : 1
      : elapsed == const Duration(days: 7).inMilliseconds
      ? count + 1
      : 1;
  return WeeklyStreakProgress(
    count: nextCount,
    weekStartMillis: currentStart,
  );
}
