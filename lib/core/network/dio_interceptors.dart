import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

import 'api_exceptions.dart';
import 'dio_config.dart';

/// Converts Dio errors into typed [ApiException] subtypes at the boundary,
/// so repositories never parse raw `DioException`.
class ErrorNormalizingInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final type = err.type;
    final message = err.message ?? 'Network error';

    final ApiException exception = switch (type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout =>
        const TimeoutException('Connection timed out'),
      DioExceptionType.connectionError =>
        const NetworkException('No internet connection'),
      DioExceptionType.badResponse =>
        ApiException(
          message,
          statusCode: err.response?.statusCode,
        ),
      DioExceptionType.cancel => const UnknownException('Request cancelled'),
      DioExceptionType.unknown => UnknownException(message),
      DioExceptionType.badCertificate =>
        const NetworkException('Invalid SSL certificate'),
    };

    handler.next(
      err.copyWith(
        error: exception,
      ),
    );
  }
}

/// Automatic retry for transient failures (timeouts, connection errors,
/// 5xx responses) with capped exponential backoff.
///
/// Executes up to [DioConfig.maxRetries] retries. The first retry waits
/// [DioConfig.retryBaseDelay], doubling each attempt up to
/// [DioConfig.maxRetryDelay] — protecting remote APIs from thundering herds.
/// A request marked [RequestOptions.extra] key `noRetry` is never retried.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({required DioConfig config, Dio? dio})
      : _maxRetries = config.maxRetries,
        _baseDelay = config.retryBaseDelay,
        _maxDelay = config.maxRetryDelay,
        _refDio = dio;

  final int _maxRetries;
  final Duration _baseDelay;
  final Duration _maxDelay;
  final Dio? _refDio;

  static const String noRetryKey = 'noRetry';

  bool _isRetryable(DioException err) {
    if (err.requestOptions.extra[noRetryKey] == true) return false;
    if (err.type == DioExceptionType.cancel) return false;
    final error = err.error;
    if (error is ApiException) {
      return switch (error) {
        NetworkException() || TimeoutException() => true,
        ParsingException() || UnknownException() => false,
        // 5xx server errors are transient — retry them. 4xx are permanent.
        ApiException e => e.isServerError,
      };
    }
    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError ||
      DioExceptionType.unknown => true,
      // 5xx server errors are transient — retry them.
      DioExceptionType.badResponse => _isServerError(err),
      _ => false,
    };
  }

  bool _isServerError(DioException err) {
    final statusCode = err.response?.statusCode;
    return statusCode != null && statusCode >= 500;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_isRetryable(err)) {
      handler.next(err);
      return;
    }

    final retries = err.requestOptions.extra[_attemptKey] as int? ?? 0;
    final attempt = retries + 1;
    if (attempt > _maxRetries) {
      handler.next(err);
      return;
    }

    final options = err.requestOptions;
    options.extra[_attemptKey] = attempt;

    // Exponential backoff: base * 2^(attempt-1), capped.
    var delay = _baseDelay * (1 << (attempt - 1));
    if (delay > _maxDelay) delay = _maxDelay;

    await Future<void>.delayed(delay);

    try {
      if (_refDio != null) {
        final response = await _refDio.fetch<dynamic>(options);
        handler.resolve(response);
      } else {
        handler.next(err);
      }
    } catch (e) {
      handler.next(err);
    }
  }

  static const String _attemptKey = 'retryAttempt';
}

/// Parses raw JSON string bodies into typed maps for consistency.
///
/// Some servers return `Content-Type: text/plain` (or the SDK default string
/// transformer) so `response.data` arrives as a raw `String`. This interceptor
/// normalizes those to `Map<String, dynamic>` / `List<dynamic>` via
/// `json.decode`, while leaving already-parsed JSON untouched.
class JsonParsingInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final data = response.data;
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isNotEmpty) {
        try {
          response.data = json.decode(trimmed);
        } on FormatException {
          // Not JSON — leave raw string for the caller.
        }
      }
    }
    handler.next(response);
  }
}

/// Structured request/response logging (debug builds only).
class LoggingInterceptor extends Interceptor {
  final _logger = Logger();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _logger.d('→ ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _logger.d('← ${response.statusCode} ${response.requestOptions.uri}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _logger.e('✕ ${err.type} ${err.requestOptions.uri} — ${err.message}');
    handler.next(err);
  }
}