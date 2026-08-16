import 'dart:math';

import 'package:logger/logger.dart';

/// Structured logger with correlation IDs for request tracing.
///
/// Usage:
/// ```dart
/// final log = AppLogger(category: 'ProductLookup');
/// final ctx = log.start('lookupBarcode', barcode: '123456');
/// try {
///   final result = await provider.lookupBarcode('123456');
///   ctx.success('found');
/// } catch (e, st) {
///   ctx.error('failed', error: e, stackTrace: st);
/// }
/// ```
class AppLogger {
  AppLogger({
    required this.category,
    Level minLevel = Level.debug,
    LogPrinter? printer,
  }) : _logger = Logger(
          level: minLevel,
          printer: printer ?? _PrettyPrinter(),
          filter: _CategoryFilter(category),
        );

  final String category;
  final Logger _logger;

  /// Creates a new correlation context for a single logical operation.
  LogContext start(String operation, {Map<String, Object?>? extra}) {
    final correlationId = _generateCorrelationId();
    return LogContext._(
      logger: _logger,
      category: category,
      operation: operation,
      correlationId: correlationId,
      extra: extra,
      startTime: DateTime.now(),
    );
  }

  /// Logs a one-off message without a context.
  void log(Level level, String message, {Object? error, StackTrace? stackTrace, Map<String, Object?>? extra}) {
    _logger.log(level, _formatMessage(null, null, message, extra), error: error, stackTrace: stackTrace);
  }

  String _generateCorrelationId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();
    return List.generate(8, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  String _formatMessage(
    String? correlationId,
    String? operation,
    String message,
    Map<String, Object?>? extra,
  ) {
    final buffer = StringBuffer();
    buffer.write('[$category]');
    if (correlationId != null) buffer.write(' [$correlationId]');
    if (operation != null) buffer.write(' $operation:');
    buffer.write(' $message');
    if (extra != null && extra.isNotEmpty) {
      buffer.write(' | ');
      buffer.write(extra.entries.map((e) => '${e.key}=${e.value}').join(', '));
    }
    return buffer.toString();
  }
}

/// Context for a single traced operation (start → success/error).
///
/// Ensures every logical call gets a matching end log with duration.
class LogContext {
  LogContext._({
    required this._logger,
    required this.category,
    required this.operation,
    required this.correlationId,
    required this.extra,
    required this.startTime,
  });

  final Logger _logger;
  final String category;
  final String operation;
  final String correlationId;
  final Map<String, Object?>? extra;
  final DateTime startTime;
  bool _finished = false;

  /// Marks the operation as successful.
  void success(String message, {Map<String, Object?>? extra}) {
    _finish(Level.info, '✓ $message', extra);
  }

  /// Marks the operation as failed.
  void error(String message, {Object? error, StackTrace? stackTrace, Map<String, Object?>? extra}) {
    _finish(Level.error, '✗ $message', extra, error: error, stackTrace: stackTrace);
  }

  /// Marks the operation as a warning (unexpected but handled).
  void warn(String message, {Map<String, Object?>? extra}) {
    _finish(Level.warning, '⚠ $message', extra);
  }

  /// Logs a message at any level without finishing the context.
  void log(Level level, String message, {Map<String, Object?>? extra}) {
    final mergedExtra = <String, Object?>{}
      ..addAll(extra ?? {})
      ..addAll({'duration_ms': DateTime.now().difference(startTime).inMilliseconds});

    _logger.log(
      level,
      _formatMessage(correlationId, operation, message, mergedExtra),
    );
  }

  void _finish(
    Level level,
    String message,
    Map<String, Object?>? extra, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (_finished) return;
    _finished = true;

    final duration = DateTime.now().difference(startTime);
    final mergedExtra = <String, Object?>{}
      ..addAll(extra ?? {})
      ..addAll({'duration_ms': duration.inMilliseconds});

    _logger.log(
      level,
      _formatMessage(correlationId, operation, message, mergedExtra),
      error: error,
      stackTrace: stackTrace,
    );
  }

  String _formatMessage(
    String correlationId,
    String operation,
    String message,
    Map<String, Object?>? extra,
  ) {
    final buffer = StringBuffer();
    buffer.write('[$category] [$correlationId] $operation:');
    buffer.write(' $message');
    if (extra != null && extra.isNotEmpty) {
      buffer.write(' | ');
      buffer.write(extra.entries.map((e) => '${e.key}=${e.value}').join(', '));
    }
    return buffer.toString();
  }
}

class _CategoryFilter extends LogFilter {
  _CategoryFilter(this.category);
  final String category;

  @override
  bool shouldLog(LogEvent event) {
    return event.message.toString().contains('[$category]');
  }
}

class _PrettyPrinter extends LogPrinter {
  @override
  List<String> log(LogEvent event) {
    final color = _levelColor(event.level);
    final reset = '\x1B[0m';
    return ['$color${event.message}$reset'];
  }

  String _levelColor(Level level) {
    return switch (level) {
      Level.trace => '\x1B[90m', // grey
      Level.debug => '\x1B[36m', // cyan
      Level.info => '\x1B[32m',  // green
      Level.warning => '\x1B[33m', // yellow
      Level.error => '\x1B[31m',  // red
      Level.fatal => '\x1B[35m',  // magenta
      _ => '',
    };
  }
}