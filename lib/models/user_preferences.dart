class UserPreferences {
  static const currentStreakFormatVersion = 2;

  const UserPreferences({
    this.favorites = const [],
    this.streakEnabled = false,
    this.streakCount = 0,
    this.streakWeekStart,
    this.streakFormatVersion = currentStreakFormatVersion,
    this.dietaryPreferences = const [],
    this.allergens = const [],
    this.nutritionGoals = const [],
    this.updatedAt,
    this.syncPending = false,
  });

  final List<String> favorites;
  final bool streakEnabled;
  final int streakCount;
  final int? streakWeekStart;
  final int streakFormatVersion;
  final List<String> dietaryPreferences;
  final List<String> allergens;
  final List<String> nutritionGoals;
  final DateTime? updatedAt;
  final bool syncPending;

  UserPreferences copyWith({
    List<String>? favorites,
    bool? streakEnabled,
    int? streakCount,
    int? streakWeekStart,
    int? streakFormatVersion,
    bool clearStreakWeekStart = false,
    List<String>? dietaryPreferences,
    List<String>? allergens,
    List<String>? nutritionGoals,
    DateTime? updatedAt,
    bool? syncPending,
  }) {
    return UserPreferences(
      favorites: favorites ?? this.favorites,
      streakEnabled: streakEnabled ?? this.streakEnabled,
      streakCount: streakCount ?? this.streakCount,
      streakWeekStart: clearStreakWeekStart
          ? null
          : streakWeekStart ?? this.streakWeekStart,
      streakFormatVersion: streakFormatVersion ?? this.streakFormatVersion,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      allergens: allergens ?? this.allergens,
      nutritionGoals: nutritionGoals ?? this.nutritionGoals,
      updatedAt: updatedAt ?? this.updatedAt,
      syncPending: syncPending ?? this.syncPending,
    );
  }

  Map<String, dynamic> toLocalMap() => {
    'favorites': favorites,
    'streakEnabled': streakEnabled,
    'streakCount': streakCount,
    'streakWeekStart': streakWeekStart,
    'streakFormatVersion': streakFormatVersion,
    'dietaryPreferences': dietaryPreferences,
    'allergens': allergens,
    'nutritionGoals': nutritionGoals,
    'updatedAt': updatedAt?.toIso8601String(),
    'syncPending': syncPending,
  };

  factory UserPreferences.fromLocalMap(Map<String, dynamic> map) {
    final storedStreakVersion = _storedStreakVersion(
      map['streakFormatVersion'],
    );
    return UserPreferences(
      favorites: _stringList(map['favorites']),
      streakEnabled: map['streakEnabled'] == true,
      streakCount: _streakCount(map['streakCount'], storedStreakVersion),
      streakWeekStart: _intValue(map['streakWeekStart']),
      streakFormatVersion: _currentStreakVersion(storedStreakVersion),
      dietaryPreferences: _stringList(map['dietaryPreferences']),
      allergens: _stringList(map['allergens']),
      nutritionGoals: _stringList(map['nutritionGoals']),
      updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? ''),
      syncPending: map['syncPending'] == true,
    );
  }

  factory UserPreferences.fromFirestoreMap(Map<String, dynamic> map) {
    final storedStreakVersion = _storedStreakVersion(
      map['streakFormatVersion'],
    );
    final rawUpdatedAt = map['updatedAt'];
    final updatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '');
    return UserPreferences(
      favorites: _stringList(map['favorites']),
      streakEnabled: map['streakEnabled'] == true,
      streakCount: _streakCount(map['streakCount'], storedStreakVersion),
      streakWeekStart: _intValue(map['streakWeekStart']),
      streakFormatVersion: _currentStreakVersion(storedStreakVersion),
      dietaryPreferences: _stringList(map['dietaryPreferences']),
      allergens: _stringList(map['allergens']),
      nutritionGoals: _stringList(map['nutritionGoals']),
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
    'favorites': favorites,
    'streakEnabled': streakEnabled,
    'streakCount': streakCount,
    'streakWeekStart': streakWeekStart,
    'streakFormatVersion': streakFormatVersion,
    'dietaryPreferences': dietaryPreferences,
    'allergens': allergens,
    'nutritionGoals': nutritionGoals,
  };

  static List<String> _stringList(Object? value) => value is Iterable
      ? value.whereType<String>().toSet().toList()
      : const <String>[];

  static int? _intValue(Object? value) => value is int
      ? value
      : value is num
      ? value.toInt()
      : null;

  static int _storedStreakVersion(Object? value) => _intValue(value) ?? 1;

  static int _currentStreakVersion(int storedVersion) {
    return storedVersion < currentStreakFormatVersion
        ? currentStreakFormatVersion
        : storedVersion;
  }

  static int _streakCount(Object? value, int storedVersion) {
    final count = _intValue(value) ?? 0;
    if (storedVersion < currentStreakFormatVersion) {
      return count > 0 ? 1 : 0;
    }
    return count < 0 ? 0 : count;
  }
}
