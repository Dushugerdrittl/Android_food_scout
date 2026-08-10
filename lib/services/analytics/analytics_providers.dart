import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics_service.dart';

/// Provides the single [AnalyticsService] used app-wide.
///
/// Override in tests with a fake/mock service. Presentation code reads this
/// provider and never imports `firebase_analytics` directly (vendor-wrapper
/// rule, ADR-15).
///
/// **No analytics events are logged at wiring time** — events only fire when
/// a method is explicitly invoked by feature code.
final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => AnalyticsService(),
);