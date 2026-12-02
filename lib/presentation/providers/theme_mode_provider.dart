import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/hive_boxes.dart';
import '../../services/cache/offline_cache_providers.dart';

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final database = ref.watch(offlineCacheDatabaseProvider);
    if (!database.isInitialized) return ThemeMode.system;
    return switch (database.settings.get(SettingsKeys.themeMode)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final database = ref.read(offlineCacheDatabaseProvider);
    if (!database.isInitialized) {
      throw StateError(
        'Local storage is not ready to save appearance settings.',
      );
    }

    final previousMode = state;
    state = mode;
    try {
      await database.settings.put(SettingsKeys.themeMode, mode.name);
    } on Object {
      state = previousMode;
      rethrow;
    }
  }
}
