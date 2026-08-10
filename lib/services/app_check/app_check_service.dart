import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// High-level, reusable wrapper around Firebase App Check.
///
/// Lives in `services/app_check/` per the vendor-wrapper rule (ADR-15): no
/// feature/presentation code ever imports `firebase_app_check` directly —
/// callers use [activate] once at startup and stay decoupled from the SDK.
///
/// **Best-effort**: App Check guards Firebase backend endpoints, but it must
/// never block app startup. Unsupported environments are skipped, and any
/// activation failure is swallowed — the app continues to run,
/// offline-first cache intact.
///
/// **No UI is involved** — this service only activates attestation and reads
/// tokens. Wiring into `main()` is deferred (call [activate] there after
/// Firebase Core init).
class AppCheckService {
  AppCheckService({
    FirebaseAppCheck? appCheck,
    bool Function()? isUnsupportedPlatform,
  })  : _appCheck = appCheck ?? FirebaseAppCheck.instance,
        _isUnsupportedPlatform =
            isUnsupportedPlatform ?? _defaultUnsupportedPlatform;

  final FirebaseAppCheck _appCheck;

  /// Test seam — allows overriding environment detection in unit tests.
  final bool Function() _isUnsupportedPlatform;

  /// Whether the current environment does not support App Check.
  bool get isUnsupportedPlatform => _isUnsupportedPlatform();

  /// Activates App Check attestation.
  ///
  /// Supported by default:
  /// - **Android** — Play Integrity
  /// - **iOS/macOS** — Device Check / App Attest
  ///
  /// Unsupported environments are skipped gracefully:
  /// - **Web** — requires a reCAPTCHA v3 provider (site key not configured)
  /// - **Windows/Linux** — desktop SDK requires the debug-token provider
  ///
  /// Activation failures (missing Play Services, attestation unavailable,
  /// provider not registered) are swallowed.
  Future<void> activate() async {
    if (isUnsupportedPlatform) {
      return;
    }

    try {
      await _appCheck.activate();
    } on UnimplementedError {
      // Flutter-side no-op / platform without a registered provider.
    } on Exception {
      // Attestation unavailable (e.g. no Google Play services on Android).
    }
  }

  /// Fetches the current App Check token.
  ///
  /// Returns `null` on failure — token reads are best-effort.
  /// `forceRefresh` bypasses the cached token.
  Future<String?> getToken({bool forceRefresh = false}) async {
    try {
      return await _appCheck.getToken(forceRefresh);
    } on Exception {
      return null;
    }
  }

  /// Default unsupported-environment detection.
  ///
  /// - Web needs a reCAPTCHA v3 provider (site key not configured).
  /// - Windows/Linux desktop builds have no Play Integrity / Device Check
  ///   equivalent without the debug-token provider.
  static bool _defaultUnsupportedPlatform() {
    if (kIsWeb) {
      return true;
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux => true,
      _ => false,
    };
  }
}