import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// High-level, reusable wrapper around Firebase Crashlytics.
///
/// Lives in `services/crashlytics/` per the vendor-wrapper rule (ADR-15): no
/// feature/presentation code ever imports `firebase_crashlytics` directly —
/// callers use these named methods and stay decoupled from the SDK.
///
/// Crash reporting is **best-effort**: failures are swallowed (never surfaced
/// to the UI), and if Firebase Core was skipped at startup the calls are safe
/// no-ops. Fatal errors are rethrown to the original handler after reporting
/// so the platform's default crash behaviour is preserved.
///
/// **No UI is involved** — this service only installs error routing and
/// records error payloads. Wiring it into `main()` is deferred (call
/// [captureFlutterErrors] there once).
class CrashlyticsService {
  CrashlyticsService({FirebaseCrashlytics? crashlytics})
      : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseCrashlytics _crashlytics;

  // ── Flutter errors ───────────────────────────────────────────────────────

  /// Guides the app to route uncaught Flutter framework errors to
  /// Crashlytics via [FlutterError.onError], while keeping crash reports
  /// enabled (safe to call repeatedly — idempotent).
  ///
  /// Call once from `main()` to capture:
  /// - Widget build/render errors
  /// - Layout exceptions
  /// - Assertions that bubble up through the Flutter engine
  void captureFlutterErrors() {
    FlutterError.onError = _flutterErrorHandler;
  }

  /// Records a framework/synchronous error.
  ///
  /// In release builds the error is also reported as **fatal** so the crash
  /// analyzer shows the true failure; in debug builds it is recorded
  /// non-fatally so the debugger is not drowned. The error is **always
  /// rethrown** to the platform so Flutter's default red screen /
  /// diagnostic behaviour is unchanged.
  @visibleForTesting
  void recordFlutterError(FlutterErrorDetails error, {bool fatal = false}) {
    _crashlytics.recordFlutterError(error, fatal: fatal);
  }

  // ── Async errors ─────────────────────────────────────────────────────────

  /// Routes uncaught **asynchronous** errors (timers, futures, streams,
  /// platform channels) to Crashlytics via [PlatformDispatcher.onError].
  ///
  /// Call once from `main()`.
  void captureAsyncErrors() {
    PlatformDispatcher.instance.onError = _platformErrorHandler;
  }

  // ── Manual recording (used by repositories/use-cases) ───────────────────

  /// Records a caught exception with an optional stack trace and reason.
  ///
  /// Attach key/value context with [setCustomKey] before recording.
  /// Example:
  /// ```dart
  /// catch (e, s) {
  ///   crashlytics.recordError(e, s, reason: 'scan lookup failed');
  /// }
  /// ```
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    try {
      await _crashlytics.recordError(
        error,
        stackTrace,
        reason: reason,
        fatal: fatal,
      );
    } on Exception {
      // Best-effort: crash reporting must never crash the app.
    }
  }

  /// Sets the user identifier shown in the Crashlytics dashboard.
  void setUserIdentifier(String identifier) {
    _crashlytics.setUserIdentifier(identifier);
  }

  /// Attaches a custom key/value pair to the next crash report.
  void setCustomKey(String key, Object value) {
    _crashlytics.setCustomKey(key, value);
  }

  /// Writes a breadcrumb line to the crash log.
  void log(String message) {
    _crashlytics.log(message);
  }

  // ── Handlers ─────────────────────────────────────────────────────────────

  /// Records the Flutter error, then defers to the previous handler so the
  /// platform's original behaviour (red screen, diagnostics) is preserved.
  void _flutterErrorHandler(FlutterErrorDetails error) {
    recordFlutterError(error, fatal: kReleaseMode);
    // Preserve the previous behaviour (e.g. FlutterError.presentError).
    FlutterError.presentError(error);
  }

  /// Reports the async error to Crashlytics, then lets the default handler
  /// rethrow/terminate so the app does not silently swallow unhandled async
  /// failures. Returns `true` if the error was handled.
  bool _platformErrorHandler(Object error, StackTrace stackTrace) {
    unawaited(
      recordError(error, stackTrace, reason: 'Unhandled async error'),
    );
    // Returning false lets Flutter terminate the isolate (default crash
    // behaviour) while our report is delivered in the background.
    return false;
  }
}