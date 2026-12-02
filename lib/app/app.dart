import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_strings.dart';
import '../presentation/providers/app_sync_initializer_provider.dart';
import '../presentation/providers/theme_mode_provider.dart';
import '../presentation/widgets/error_boundary.dart';
import '../theme/app_theme.dart';
import 'routes/app_router.dart';

/// Root application widget (blueprint: `app/app.dart`).
///
/// Wires the Riverpod-provided [GoRouter] into a Material 3
/// `MaterialApp.router`. Theme follows the system setting (light/dark).
///
/// Also initializes cloud sync for authenticated users on startup.
class ScoutApp extends ConsumerWidget {
  const ScoutApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Initialize cloud sync on app startup (triggers sync if authenticated)
    ref.watch(appSyncInitializerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) {
        return ErrorBoundary(child: child ?? const ErrorFallbackScreen());
      },
    );
  }
}
