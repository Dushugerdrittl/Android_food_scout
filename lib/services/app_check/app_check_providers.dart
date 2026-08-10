import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_check_service.dart';

/// Provides the single [AppCheckService] used app-wide.
///
/// Override in tests with a fake service. Sources of truth:
/// - `ref.read(appCheckServiceProvider).activate()` — called from `main()`
///   after Firebase Core init (deferred; **not** run at wiring time).
/// - `ref.read(appCheckServiceProvider).isUnsupportedPlatform` — lets
///   repositories decide whether App Check token enrichment applies.
///
/// No feature/presentation code imports `firebase_app_check` directly
/// (vendor-wrapper rule, ADR-15).
///
/// No UI is touched by this provider.
final appCheckServiceProvider = Provider<AppCheckService>(
  (ref) => AppCheckService(),
);