import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../presentation/widgets/error_boundary.dart';

/// Installs process-wide Flutter / platform / zone error hooks so an
/// unexpected exception never takes the whole app down.
///
/// Widget-build failures render [ErrorFallbackScreen] via [ErrorWidget.builder]
/// instead of the red "error" box. Uncaught async errors are logged and marked
/// handled so the isolate stays alive.
abstract final class GlobalErrorHandler {
  GlobalErrorHandler._();

  static bool _installed = false;

  /// Idempotent: safe to call from tests and from [main].
  static void install() {
    if (_installed) return;
    _installed = true;

    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      _log('FlutterError', details.exception, details.stack);
      // Keep the default debug dump so `--debug` still shows the stack.
      if (previousOnError != null) {
        previousOnError(details);
      } else {
        FlutterError.presentError(details);
      }
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      _log('PlatformDispatcher', error, stack);
      return true; // handled — do not kill the isolate
    };

    ErrorWidget.builder = (details) {
      return ErrorFallbackScreen(
        message: kReleaseMode
            ? null
            : details.exceptionAsString(),
      );
    };
  }

  /// Zone error sink for [runZonedGuarded].
  static void onZoneError(Object error, StackTrace stack) {
    _log('Zone', error, stack);
  }

  static void _log(String source, Object error, StackTrace? stack) {
    debugPrint('[$source] $error');
    if (stack != null && kDebugMode) {
      debugPrint('$stack');
    }
  }
}
