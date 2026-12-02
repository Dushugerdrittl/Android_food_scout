import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/cache/offline_cache_database.dart';
import '../providers/app_sync_initializer_provider.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/theme_mode_provider.dart';

/// Lifecycle phases for the splash screen's bootstrap.
enum SplashPhase { booting, done, failed }

/// Minimum time the brand is visible before the splash hands off.
const Duration _minBrandHold = Duration(milliseconds: 700);

final splashStorageInitializationProvider = Provider<Future<void> Function()>(
  (ref) => OfflineCacheDatabase.instance.initialize,
);

/// Injectable bootstrap work for the splash screen.
///
/// The production default opens Hive and holds the brand only for its entrance
/// animation. Authentication starts only after the user makes a choice.
final splashBootstrapProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    await ref.read(splashStorageInitializationProvider)();
    ref.invalidate(themeModeProvider);
    await Future<void>.delayed(_minBrandHold);
  };
});

/// Drives the splash bootstrap state machine.
///
/// Kicks off on first read. Both terminal phases ([SplashPhase.done] and
/// [SplashPhase.failed]) advance to the next screen — a bootstrap failure must
/// never block the app from starting.
class SplashController extends Notifier<SplashPhase> {
  @override
  SplashPhase build() {
    _bootstrap();
    return SplashPhase.booting;
  }

  Future<void> _bootstrap() async {
    try {
      await ref.read(splashBootstrapProvider)();
      ref.read(syncQueueServiceProvider.notifier).syncNow();
      ref.invalidate(appSyncInitializerProvider);
      state = SplashPhase.done;
    } catch (_) {
      // Non-fatal: Hive/dotenv are enhancements. Proceed to the next screen.
      state = SplashPhase.failed;
    }
  }
}

final splashControllerProvider =
    NotifierProvider<SplashController, SplashPhase>(SplashController.new);
