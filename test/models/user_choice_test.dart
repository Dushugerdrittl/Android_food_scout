import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/user_choice.dart';

void main() {
  test(
    'legacy choice JSON remains readable and new food-log data round-trips',
    () {
      final legacy = UserChoice.fromJson({
        'id': 'old',
        'productName': 'Legacy product',
        'score': 70,
        'riskLevel': 'low',
        'scannedAt': '2026-12-01T10:00:00.000Z',
      });
      final foodLog = UserChoice(
        id: 'food-1',
        productName: 'Snack',
        score: null,
        riskLevel: null,
        scannedAt: DateTime.utc(2026, 12, 2, 10),
        consumedAt: DateTime.utc(2026, 12, 2, 10),
        consumedGrams: 50,
      );

      final restored = UserChoice.fromJson(foodLog.toJson());

      expect(legacy.consumedAt, isNull);
      expect(legacy.score, 70);
      expect(restored.consumedAt, foodLog.consumedAt);
      expect(restored.consumedGrams, 50);
      expect(restored.score, isNull);
    },
  );
}
