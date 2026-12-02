import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:scout_analysis/core/constants/hive_boxes.dart';
import 'package:scout_analysis/presentation/providers/theme_mode_provider.dart';
import 'package:scout_analysis/presentation/widgets/theme_mode_selector.dart';
import 'package:scout_analysis/services/cache/offline_cache_providers.dart';
import 'package:scout_analysis/services/cache/offline_cache_database.dart';

void main() {
  late Directory tempDir;
  late OfflineCacheDatabase database;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('food_scout_theme_test');
    database = OfflineCacheDatabase(
      hiveInit: () async => Hive.init(tempDir.path),
    );
    await database.initialize();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test(
    'theme mode defaults to system and persists across provider rebuilds',
    () async {
      final container = ProviderContainer(
        overrides: [offlineCacheDatabaseProvider.overrideWithValue(database)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(database.settings.get(SettingsKeys.themeMode), 'dark');

      container.invalidate(themeModeProvider);
      expect(container.read(themeModeProvider), ThemeMode.dark);
    },
  );

  testWidgets('selector shows the current mode and available choices', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [offlineCacheDatabaseProvider.overrideWithValue(database)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ThemeModeSelector())),
      ),
    );
    expect(find.text('Follow your device setting'), findsOneWidget);
    final selector = tester.widget<SegmentedButton<ThemeMode>>(
      find.byType(SegmentedButton<ThemeMode>),
    );
    expect(selector.selected, {ThemeMode.system});
    expect(selector.segments.map((segment) => segment.value), [
      ThemeMode.system,
      ThemeMode.light,
      ThemeMode.dark,
    ]);
  });
}
