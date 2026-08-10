import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'crashlytics_service.dart';

/// Provides the single [CrashlyticsService] used app-wide.
///
/// Override in tests with a fake/mock service. Repositories/use-cases read
/// this provider (e.g. to call [CrashlyticsService.recordError]) and never
/// import `firebase_crashlytics` directly (vendor-wrapper rule, ADR-15).
///
/// **No error routing is installed at wiring time** —
/// [crashlyticsServiceProvider] only constructs the service. Activation
/// happens in `main()` when
/// `captureFlutterErrors()`/`captureAsyncErrors()` are explicitly called.
///
/// No UI is touched by this provider.
final crashlyticsServiceProvider = Provider<CrashlyticsService>(
  (ref) => CrashlyticsService(),
);