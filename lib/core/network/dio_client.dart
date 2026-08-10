import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_exceptions.dart';
import 'dio_config.dart';
import 'dio_interceptors.dart';

/// Configurable Dio factory with timeout, logging, retry, and JSON parsing.
///
/// Builds a fully-wired [Dio] from a [DioConfig]:
/// - **Timeout** — connect/receive/send from the config (env-driven via [DioConfig.fromAppConfig]).
/// - **Logging** — [LoggingInterceptor] when [DioConfig.enableLogging] is true (debug builds).
/// - **Retry** — [RetryInterceptor] with capped exponential backoff for transient failures.
/// - **JSON parsing** — [JsonParsingInterceptor] normalizes string bodies to maps/lists.
/// - **Error normalization** — [ErrorNormalizingInterceptor] maps Dio exceptions to
///   [ApiException] subtypes ([TimeoutException], [NetworkException], etc.).
///
/// Create purpose-built clients per integration:
/// ```dart
/// final dio = DioClient.fromConfig(DioConfig(baseUrl: 'https://api.example.com'));
/// final dio = DioClient.fromAppConfig(baseUrl: 'https://…', enableLogging: true);
/// ```
///
/// The singleton exposes the default app-wide client (Open Food Facts and
/// future REST integrations) — `DioClient.instance.dio`. No API integrations
/// are defined in this file.
class DioClient {
  DioClient._(this.dio);

  static final DioClient _instance = DioClient.fromConfig(
    DioConfig.fromAppConfig(
      baseUrl: '',
      enableLogging: !AppConfig.instance.isProduction,
    ),
  );

  /// The app-wide Dio client (singleton for backward compatibility).
  static DioClient get instance => _instance;

  /// The fully-wired [Dio] instance for this client.
  final Dio dio;

  /// Builds a client from a full [DioConfig].
  factory DioClient.fromConfig(DioConfig config) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: config.connectTimeout,
        receiveTimeout: config.receiveTimeout,
        sendTimeout: config.sendTimeout,
        responseType: config.responseType,
        headers: Map<String, dynamic>.from(config.additionalHeaders),
      ),
    );

    // Self-reference lets the retry interceptor re-issue requests.
    final retry = RetryInterceptor(config: config, dio: dio);

    dio.interceptors.addAll([
      retry,
      ErrorNormalizingInterceptor(),
      JsonParsingInterceptor(),
      if (config.enableLogging) LoggingInterceptor(),
    ]);

    // Retry runs first so it sees the raw Dio error before normalization;
    // re-issued requests pass through the whole pipeline on each attempt.

    return DioClient._(dio);
  }

  /// Builds a client from [AppConfig] (env-driven timeouts).
  factory DioClient.fromAppConfig({
    String baseUrl = '',
    bool enableLogging = false,
  }) {
    return DioClient.fromConfig(
      DioConfig.fromAppConfig(
        baseUrl: baseUrl,
        enableLogging: enableLogging,
      ),
    );
  }
}