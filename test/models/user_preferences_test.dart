import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/user_preferences.dart';

void main() {
  test(
    'local serialization preserves account preferences and pending sync',
    () {
      final preferences = UserPreferences(
        favorites: const ['barcode-a', 'barcode-b'],
        streakEnabled: true,
        streakCount: 4,
        streakWeekStart: 1_767_312_000_000,
        dietaryPreferences: const ['dairyFree', 'vegetarian'],
        allergens: const ['peanut', 'treeNut'],
        nutritionGoals: const ['lowerSodium', 'moreFiber'],
        updatedAt: DateTime.utc(2026, 1, 5, 10),
        syncPending: true,
      );

      final restored = UserPreferences.fromLocalMap(preferences.toLocalMap());

      expect(restored.favorites, preferences.favorites);
      expect(restored.streakEnabled, isTrue);
      expect(restored.streakCount, 4);
      expect(restored.streakWeekStart, preferences.streakWeekStart);
      expect(restored.dietaryPreferences, preferences.dietaryPreferences);
      expect(restored.allergens, preferences.allergens);
      expect(restored.nutritionGoals, preferences.nutritionGoals);
      expect(restored.updatedAt, preferences.updatedAt);
      expect(restored.syncPending, isTrue);
    },
  );

  test('legacy weekly scan totals migrate to one known active week', () {
    final preferences = UserPreferences.fromLocalMap({
      'streakEnabled': true,
      'streakCount': 12,
      'streakWeekStart': 1_767_312_000_000,
    });

    expect(preferences.streakCount, 1);
    expect(
      preferences.streakFormatVersion,
      UserPreferences.currentStreakFormatVersion,
    );
    expect(
      UserPreferences.fromLocalMap(preferences.toLocalMap()).streakCount,
      1,
    );
  });

  test('legacy Firestore weekly scan totals migrate on read', () {
    final preferences = UserPreferences.fromFirestoreMap({
      'streakCount': 5,
      'streakWeekStart': 1_767_312_000_000,
    });

    expect(preferences.streakCount, 1);
    expect(
      preferences.toFirestoreMap()['streakFormatVersion'],
      UserPreferences.currentStreakFormatVersion,
    );
  });

  test('Firestore preferences preserve food profile fields', () {
    final preferences = UserPreferences.fromFirestoreMap({
      'allergens': ['peanut'],
      'nutritionGoals': ['lowerSugar'],
    });

    expect(preferences.allergens, ['peanut']);
    expect(preferences.nutritionGoals, ['lowerSugar']);
    expect(preferences.toFirestoreMap()['allergens'], ['peanut']);
    expect(preferences.toFirestoreMap()['nutritionGoals'], ['lowerSugar']);
  });
}
