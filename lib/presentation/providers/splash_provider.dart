import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/cache/offline_cache_database.dart';
import '../../services/firebase/firebase_auth_service.dart';
import '../providers/sync_queue_provider.dart';
import 'app_sync_initializer_provider.dart';

/// Lifecycle phases for the splash screen's bootstrap.
enum SplashPhase { booting, done, failed }

/// Minimum time the brand is visible before the splash hands off.
const Duration _minBrandHold = Duration(milliseconds: 1600);

/// Injectable bootstrap work for the splash screen.
///
/// The production default opens the offline-cache Hive boxes while enforcing
/// a minimum brand-hold; tests override this with a no-op/immediate closure.
final splashBootstrapProvider = Provider<Future<void> Function()>((ref) {
  return _defaultSplashBootstrap;
});

Future<void> _defaultSplashBootstrap() async {
  await Future.wait([
    OfflineCacheDatabase.instance.initialize(),
    _ensureAnonymousSignIn(),
    Future<void>.delayed(_minBrandHold),
  ]);
}

Future<void> _ensureAnonymousSignIn() async {
  try {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await FirebaseAuthService().signInAnonymously();
    }
  } catch (e) {
    debugPrint('Auto anonymous sign-in failed: $e');
  }
}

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
