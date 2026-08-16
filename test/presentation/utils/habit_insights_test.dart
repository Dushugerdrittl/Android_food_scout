import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/user_choice.dart';
import 'package:scout_analysis/presentation/utils/habit_insights.dart';

void main() {
  group('HabitInsights', () {
    test('handles empty choice history gracefully', () {
      final insights = HabitInsights.analyze([]);

      expect(insights.totalScans, 0);
      expect(insights.averageScore, 0);
      expect(insights.trendText, contains('Start scanning'));
      expect(insights.achievements, isEmpty);
    });

    test('calculates average score correctly', () {
      final choices = [
        UserChoice(
          id: '1',
          productName: 'Cereal A',
          score: 80,
          riskLevel: 'low',
          scannedAt: DateTime.now(),
        ),
        UserChoice(
          id: '2',
          productName: 'Cereal B',
          score: 60,
          riskLevel: 'moderate',
          scannedAt: DateTime.now(),
        ),
        UserChoice(
          id: '3',
          productName: 'Cereal C',
          score: 40,
          riskLevel: 'high',
          scannedAt: DateTime.now(),
        ),
      ];

      final insights = HabitInsights.analyze(choices);

      expect(insights.totalScans, 3);
      expect(insights.averageScore, 60); // (80+60+40)/3
    });

    test('awards achievement for 5+ scans', () {
      final choices = List.generate(
        5,
        (i) => UserChoice(
          id: '$i',
          productName: 'Product $i',
          score: 75,
          riskLevel: 'low',
          scannedAt: DateTime.now(),
        ),
      );

      final insights = HabitInsights.analyze(choices);

      expect(insights.achievements, isNotEmpty);
      expect(insights.achievements.any((a) => a.contains('5+')), isTrue);
    });

    test('recognizes improving trend', () {
      // Old low-score choices
      final oldChoices = List.generate(
        10,
        (i) => UserChoice(
          id: 'old_$i',
          productName: 'Old Product $i',
          score: 40,
          riskLevel: 'high',
          scannedAt: DateTime.now().subtract(Duration(days: 30 - i)),
        ),
      );

      // Recent high-score choices
      final recentChoices = List.generate(
        3,
        (i) => UserChoice(
          id: 'recent_$i',
          productName: 'Recent Product $i',
          score: 85,
          riskLevel: 'low',
          scannedAt: DateTime.now().subtract(Duration(days: 2 - i)),
        ),
      );

      final allChoices = [...recentChoices, ...oldChoices];
      final insights = HabitInsights.analyze(allChoices);

      expect(insights.isImproving, isTrue);
      expect(insights.trendText.toLowerCase(), contains('great'));
    });

    test('generates actionable tips based on user patterns', () {
      final lowRiskChoices = List.generate(
        5,
        (i) => UserChoice(
          id: '$i',
          productName: 'Healthy $i',
          score: 85,
          riskLevel: 'low',
          scannedAt: DateTime.now(),
        ),
      );

      final insights = HabitInsights.analyze(lowRiskChoices);

      expect(insights.nextTip, isNotEmpty);
      expect(insights.averageScore, greaterThanOrEqualTo(80));
    });
  });
}
