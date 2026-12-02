import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_spacing.dart';
import '../providers/theme_mode_provider.dart';

class ThemeModeSelector extends ConsumerWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final scheme = Theme.of(context).colorScheme;
    final messenger = ScaffoldMessenger.maybeOf(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.palette_outlined, color: scheme.primary),
              title: const Text('Appearance'),
              subtitle: Text(switch (mode) {
                ThemeMode.system => 'Follow your device setting',
                ThemeMode.light => 'Light mode is always on',
                ThemeMode.dark => 'Dark mode is always on',
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.settings_suggest_outlined),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Dark'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) async {
                try {
                  await ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(selection.first);
                } on Object catch (error) {
                  if (context.mounted && messenger != null) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Could not save appearance setting: $error',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
