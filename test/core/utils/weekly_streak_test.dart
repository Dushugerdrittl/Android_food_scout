import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/utils/weekly_streak.dart';

void main() {
  final firstMonday = DateTime.utc(2026, 3, 2);

  test('counts at most one active week regardless of scans in that week', () {
    final firstWeekStart = weekStartUtc(firstMonday).millisecondsSinceEpoch;
    final progress = recordWeeklyActivity(
      count: 4,
      lastActiveWeekStartMillis: firstWeekStart,
      now: DateTime.utc(2026, 3, 5),
    );

    expect(progress.count, 4);
    expect(progress.weekStartMillis, firstWeekStart);
  });

  test('increments after activity in the immediately following week', () {
    final firstWeekStart = weekStartUtc(firstMonday).millisecondsSinceEpoch;
    final progress = recordWeeklyActivity(
      count: 4,
      lastActiveWeekStartMillis: firstWeekStart,
      now: DateTime.utc(2026, 3, 9),
    );

    expect(progress.count, 5);
  });

  test('restarts after missing a complete week', () {
    final firstWeekStart = weekStartUtc(firstMonday).millisecondsSinceEpoch;
    final progress = recordWeeklyActivity(
      count: 4,
      lastActiveWeekStartMillis: firstWeekStart,
      now: DateTime.utc(2026, 3, 16),
    );

    expect(progress.count, 1);
  });

  test('keeps the streak through the current and previous active week only', () {
    final firstWeekStart = weekStartUtc(firstMonday).millisecondsSinceEpoch;

    expect(
      currentWeeklyStreak(
        count: 3,
        lastActiveWeekStartMillis: firstWeekStart,
        now: DateTime.utc(2026, 3, 5),
      ),
      3,
    );
    expect(
      currentWeeklyStreak(
        count: 3,
        lastActiveWeekStartMillis: firstWeekStart,
        now: DateTime.utc(2026, 3, 9),
      ),
      3,
    );
    expect(
      currentWeeklyStreak(
        count: 3,
        lastActiveWeekStartMillis: firstWeekStart,
        now: DateTime.utc(2026, 3, 16),
      ),
      0,
    );
  });
}
