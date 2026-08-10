import 'package:collection/collection.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../firebase_options.dart';

/// Bootstraps Firebase Core for the app.
///
/// Lives in `services/firebase/` per the vendor-wrapper rule: no feature or
/// presentation code ever calls `Firebase.initializeApp` directly. Later
/// phases (Analytics, Crashlytics, Auth, Firestore) plug in below this
/// initializer — this file only handles Firebase Core.
///
/// Failures are returned as a [Result] instead of throwing so `main()` can
/// proceed gracefully: analytics/crashlytics become no-ops and the
/// offline-first cache continues to work. Firebase is an enhancement,
/// never a hard startup dependency.
class FirebaseInitializer {
  FirebaseInitializer._();

  /// Idempotent — Firebase Core cannot be initialized twice in one process
  /// (`Firebase.initializeApp` throws `FirebaseException` on re-init), and
  /// hot-restart in debug mode must not crash the app.
  ///
  /// Returns [Success] with the initialized [FirebaseApp], or [Failure] with
  /// a [FirebaseInitFailure] describing why bootstrap was skipped/failed.
  static Future<Result<FirebaseApp>> initialize() async {
    try {
      final existingApp = Firebase.apps.firstOrNull;
      if (existingApp != null) {
        return Success(existingApp);
      }

      final app = await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return Success(app);
    } on FirebaseException catch (error) {
      return Failure(
        FirebaseInitFailure(
          'Firebase Core initialization failed: ${error.code} — ${error.message}',
        ),
      );
    } catch (error) {
      return Failure(
        FirebaseInitFailure('Firebase Core initialization failed: $error'),
      );
    }
  }
}
