import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Reusable, per-integration Dio configuration.
///
/// A single [DioConfig] fully describes an HTTP client so callers can create
/// purpose-built clients (Open Food Facts, future REST APIs) with different
/// base URLs, timeouts, retry budgets, and logging — without forking code.
///
/// Defaults follow app-wide conventions (20 s timeouts, `Accept: application/json`,
/// 2 retries with capped exponential backoff). No API integrations are defined
/// here.
class DioConfig {
  const DioConfig({
    this.baseUrl = '',
    this.connectTimeout = const Duration(seconds: 20),
    this.receiveTimeout = const Duration(seconds: 20),
    this.sendTimeout = const Duration(seconds: 20),
    this.maxRetries = 2,
    this.retryBaseDelay = const Duration(milliseconds: 500),
    this.maxRetryDelay = const Duration(seconds: 5),
    this.enableLogging = false,
    this.responseType = ResponseType.json,
    this.additionalHeaders = const {'Accept': 'application/json'},
  });

  /// Timeouts for low-latency provider-chain links.
  ///
  /// Shorter than the app-wide default (20 s) so a dead/unresponsive provider
  /// fails fast and the fallback chain moves on — instead of multiplying an
  /// outage by per-provider timeouts × retries × backoff.
  static const Duration chainLinkTimeout = Duration(seconds: 6);

  /// Base URL for all requests (may be empty for path-absolute calls).
  final String baseUrl;

  /// Connect / receive / send timeouts. [Duration.zero] disables a timeout.
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;

  /// Maximum number of automatic retries for transient failures.
  final int maxRetries;

  /// Initial exponential-backoff delay between retries.
  final Duration retryBaseDelay;

  /// Cap for the exponential-backoff delay.
  final Duration maxRetryDelay;

  /// Whether request/response logging is enabled (typically debug builds).
  final bool enableLogging;

  /// How response bodies are parsed by Dio's transformer.
  final ResponseType responseType;

  /// Extra headers applied to every request.
  final Map<String, dynamic> additionalHeaders;

  /// Builds a config from [AppConfig] (env-driven timeouts).
  ///
  /// Keeps the legacy singleton behavior: timeouts come from
  /// `assets/env/.env` via [AppConfig.apiTimeout].
  factory DioConfig.fromAppConfig({
    String baseUrl = '',
    bool enableLogging = false,
  }) {
    final timeout = AppConfig.instance.apiTimeout;
    return DioConfig(
      baseUrl: baseUrl,
      connectTimeout: timeout,
      receiveTimeout: timeout,
      sendTimeout: timeout,
      enableLogging: enableLogging,
    );
  }

  /// Non-destructive copy with overrides — the "reusable configuration" entry
  /// point for creating derived clients (e.g. staging vs production).
  DioConfig copyWith({
    String? baseUrl,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    int? maxRetries,
    Duration? retryBaseDelay,
    Duration? maxRetryDelay,
    bool? enableLogging,
    ResponseType? responseType,
    Map<String, dynamic>? additionalHeaders,
  }) {
    return DioConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      connectTimeout: connectTimeout ?? this.connectTimeout,
      receiveTimeout: receiveTimeout ?? this.receiveTimeout,
      sendTimeout: sendTimeout ?? this.sendTimeout,
      maxRetries: maxRetries ?? this.maxRetries,
      retryBaseDelay: retryBaseDelay ?? this.retryBaseDelay,
      maxRetryDelay: maxRetryDelay ?? this.maxRetryDelay,
      enableLogging: enableLogging ?? this.enableLogging,
      responseType: responseType ?? this.responseType,
      additionalHeaders: additionalHeaders ?? this.additionalHeaders,
    );
  }
}
