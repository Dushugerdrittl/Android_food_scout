import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_strings.dart';
import '../theme/app_theme.dart';
import 'routes/app_router.dart';

/// Root application widget (blueprint: `app/app.dart`).
///
/// Wires the Riverpod-provided [GoRouter] into a Material 3
/// `MaterialApp.router`. Theme follows the system setting (light/dark).
class ScoutApp extends ConsumerWidget {
  const ScoutApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
