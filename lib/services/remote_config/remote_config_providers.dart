import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'remote_config_service.dart';

/// Provides the single [RemoteConfigService] used app-wide.
///
/// Override in tests with a fake/mock service. Feature code reads this
/// provider (e.g. `ref.read(remoteConfigServiceProvider).ocrEnabled`) and
/// never imports `firebase_remote_config` directly (vendor-wrapper rule,
/// ADR-15).
///
/// **No defaults are loaded and no fetch is triggered at wiring time** —
/// [remoteConfigServiceProvider] only constructs the service. Activation
/// happens in `main()` when `loadDefaults()` is explicitly called.
///
/// No feature flag is consumed by this provider.
final remoteConfigServiceProvider = Provider<RemoteConfigService>(
  (ref) => RemoteConfigService(),
);