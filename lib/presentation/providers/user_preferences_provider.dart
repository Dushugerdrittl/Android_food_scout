import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../core/utils/weekly_streak.dart';
import '../../models/user_preferences.dart';
import '../../services/auth/auth_service.dart';
import '../../services/cache/offline_cache_database.dart';
import '../../services/firebase/firestore/user_preferences_sync_service.dart';
import 'auth_providers.dart';

final userPreferencesSyncServiceProvider = Provider<UserPreferencesSyncService>(
  (ref) {
    return UserPreferencesSyncService(
      firestore: FirebaseFirestore.instance,
      authService: FirebaseAuthServiceAdapter(),
    );
  },
);

final userPreferencesCloudProvider = StreamProvider<UserPreferences?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || !user.hasCloudIdentity) {
    return Stream.value(null);
  }

  return ref
      .read(userPreferencesSyncServiceProvider)
      .watchUserPreferences()
      .map(
        (result) => switch (result) {
          Success(:final value) => value,
          Failure(:final error) => throw error,
        },
      );
});

final userPreferencesProvider =
    AsyncNotifierProvider<UserPreferencesNotifier, UserPreferences>(
      UserPreferencesNotifier.new,
    );

class UserPreferencesNotifier extends AsyncNotifier<UserPreferences> {
  @override
  Future<UserPreferences> build() async {
    final user = ref.watch(authStateProvider).valueOrNull;
    final cloudState = user?.hasCloudIdentity == true
        ? ref.watch(userPreferencesCloudProvider)
        : null;
    final local = _readLocal(user?.uid);

    if (user?.hasCloudIdentity != true) {
      return local ?? const UserPreferences();
    }

    final remoteState = cloudState!;
    if (remoteState.hasError) {
      if (local != null) return local;
      throw remoteState.error!;
    }
    if (!remoteState.hasValue) {
      return local ?? const UserPreferences();
    }

    final remote = remoteState.valueOrNull;
    if (remote == null) {
      return local ?? const UserPreferences();
    }

    if (local?.syncPending == true &&
        local!.updatedAt != null &&
        (remote.updatedAt == null ||
            local.updatedAt!.isAfter(remote.updatedAt!))) {
      return local;
    }

    await _writeLocal(user!.uid, remote);
    return remote;
  }

  Future<void> toggleFavorite(String barcode) async {
    final favorites = {..._current.favorites};
    if (!favorites.add(barcode)) favorites.remove(barcode);
    await _update(_current.copyWith(favorites: favorites.toList()..sort()));
  }

  Future<void> setDietaryPreference(String preference, bool enabled) async {
    final preferences = {..._current.dietaryPreferences};
    if (enabled) {
      preferences.add(preference);
    } else {
      preferences.remove(preference);
    }
    await _update(
      _current.copyWith(dietaryPreferences: preferences.toList()..sort()),
    );
  }

  Future<void> setAllergen(String allergen, bool enabled) async {
    final allergens = {..._current.allergens};
    if (enabled) {
      allergens.add(allergen);
    } else {
      allergens.remove(allergen);
    }
    await _update(_current.copyWith(allergens: allergens.toList()..sort()));
  }

  Future<void> setNutritionGoal(String goal, bool enabled) async {
    final goals = {..._current.nutritionGoals};
    if (enabled) {
      goals.add(goal);
    } else {
      goals.remove(goal);
    }
    await _update(_current.copyWith(nutritionGoals: goals.toList()..sort()));
  }

  Future<void> setStreakEnabled(bool enabled) async {
    await _update(_current.copyWith(streakEnabled: enabled));
  }

  Future<void> incrementStreak() async {
    final now = DateTime.now().toUtc();
    final progress = recordWeeklyActivity(
      count: _current.streakCount,
      lastActiveWeekStartMillis: _current.streakWeekStart,
      now: now,
    );
    await _update(
      _current.copyWith(
        streakCount: progress.count,
        streakWeekStart: progress.weekStartMillis,
      ),
    );
  }

  Future<Result<void>> syncPending() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null || !user.hasCloudIdentity) {
      return const Success(null);
    }
    final local = _readLocal(user.uid);
    if (local == null || !local.syncPending) return const Success(null);

    final result = await ref
        .read(userPreferencesSyncServiceProvider)
        .saveUserPreferences(local, ownerUid: user.uid);
    if (result case Success()) {
      final synced = local.copyWith(syncPending: false);
      await _writeLocal(user.uid, synced);
      if (_isCurrentUser(user.uid)) state = AsyncData(synced);
    }
    return result;
  }

  UserPreferences get _current {
    final current = state.valueOrNull;
    if (current != null) return current;
    final user = ref.read(authStateProvider).valueOrNull;
    return _readLocal(user?.uid) ?? const UserPreferences();
  }

  Future<void> _update(UserPreferences preferences) async {
    final user = ref.read(authStateProvider).valueOrNull;
    final updated = preferences.copyWith(
      updatedAt: DateTime.now().toUtc(),
      syncPending: user?.hasCloudIdentity == true,
    );
    await _writeLocal(user?.uid, updated);
    state = AsyncData(updated);
  }

  UserPreferences? _readLocal(String? uid) {
    final database = OfflineCacheDatabase.instance;
    if (!database.isInitialized) return null;
    final raw = database.settings.get(_localKey(uid));
    if (raw is! Map) return null;
    return UserPreferences.fromLocalMap(Map<String, dynamic>.from(raw));
  }

  Future<void> _writeLocal(String? uid, UserPreferences preferences) async {
    final database = OfflineCacheDatabase.instance;
    if (!database.isInitialized) return;
    await database.settings.put(_localKey(uid), preferences.toLocalMap());
  }

  String _localKey(String? uid) =>
      'user_preferences::${uid == null || uid.isEmpty ? 'unresolved' : uid}';

  bool _isCurrentUser(String uid) =>
      ref.read(authStateProvider).valueOrNull?.uid == uid;
}
