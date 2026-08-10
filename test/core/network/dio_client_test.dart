import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';
import 'package:scout_analysis/core/network/dio_client.dart';
import 'package:scout_analysis/core/network/dio_config.dart';
import 'package:scout_analysis/core/network/dio_interceptors.dart';

/// Fake [HttpClientAdapter] that invokes [onRequest] per HTTP attempt with
/// the 1-based attempt index. Return a [ResponseBody] or throw a
/// [DioException] to simulate network faults.
class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.onRequest);

  final dynamic Function(int attempt) onRequest;

  int requestCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    final result = onRequest(requestCount);
    if (result is DioException) throw result;
    if (result is ResponseBody) return result;
    throw StateError('Unexpected fake result: $result');
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  int status, [
  Map<String, dynamic> data = const {'ok': true},
]) {
  return ResponseBody.fromString(
    json.encode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

DioClient _clientWithFake(
  dynamic Function(int attempt) onRequest, {
  DioConfig config = const DioConfig(
    maxRetries: 2,
    retryBaseDelay: Duration.zero,
    maxRetryDelay: Duration.zero,
  ),
}) {
  final client = DioClient.fromConfig(config);
  client.dio.httpClientAdapter = _FakeHttpAdapter(onRequest);
  return client;
}

void main() {
  group('DioConfig (reusable configuration)', () {
    test('applies defaults', () {
      const config = DioConfig();
      expect(config.baseUrl, '');
      expect(config.connectTimeout, const Duration(seconds: 20));
      expect(config.receiveTimeout, const Duration(seconds: 20));
      expect(config.maxRetries, 2);
      expect(config.enableLogging, false);
      expect(config.responseType, ResponseType.json);
      expect(config.additionalHeaders, {'Accept': 'application/json'});
    });

    test('copyWith overrides only provided fields', () {
      const base = DioConfig(baseUrl: 'https://a.com', maxRetries: 3);
      final derived = base.copyWith(baseUrl: 'https://b.com');
      expect(derived.baseUrl, 'https://b.com');
      expect(derived.maxRetries, 3);
      expect(derived.connectTimeout, const Duration(seconds: 20));
    });
  });

  group('DioClient factory wiring', () {
    test('applies baseUrl, timeouts, headers and responseType', () {
      final client = DioClient.fromConfig(
        const DioConfig(
          baseUrl: 'https://api.test',
          connectTimeout: Duration(seconds: 7),
          additionalHeaders: {'Accept': 'application/json', 'X-Custom': 'yes'},
        ),
      );
      final options = client.dio.options;
      expect(options.baseUrl, 'https://api.test');
      expect(options.connectTimeout, const Duration(seconds: 7));
      expect(options.headers['Accept'], 'application/json');
      expect(options.headers['X-Custom'], 'yes');
      expect(options.responseType, ResponseType.json);
    });

    test('wires retry, error-normalizing and json-parsing interceptors', () {
      final client = DioClient.fromConfig(const DioConfig());
      final names =
          client.dio.interceptors.map((i) => i.runtimeType.toString()).toList();
      expect(names, contains('RetryInterceptor'));
      expect(names, contains('ErrorNormalizingInterceptor'));
      expect(names, contains('JsonParsingInterceptor'));
      expect(names, isNot(contains('LoggingInterceptor')));
    });

    test('adds logging interceptor when enabled', () {
      final client = DioClient.fromConfig(const DioConfig(enableLogging: true));
      final names =
          client.dio.interceptors.map((i) => i.runtimeType.toString()).toList();
      expect(names, contains('LoggingInterceptor'));
    });
  });

  group('RetryInterceptor', () {
    test('retries 5xx and succeeds on the second attempt', () async {
      var attempts = 0;
      final client = _clientWithFake((attempt) {
        attempts = attempt;
        return attempt == 1 ? _jsonResponse(503) : _jsonResponse(200);
      });

      final response = await client.dio.get<dynamic>('/products/890');

      expect(response.statusCode, 200);
      expect(response.data, {'ok': true});
      expect(attempts, 2);
    });

    test('gives up after max retries and surfaces normalized error', () async {
      var attempts = 0;
      final client = _clientWithFake((attempt) {
        attempts = attempt;
        return _jsonResponse(503);
      }, config: const DioConfig(
        maxRetries: 2,
        retryBaseDelay: Duration.zero,
        maxRetryDelay: Duration.zero,
      ));

      await expectLater(
        client.dio.get<dynamic>('/x'),
        throwsA(
          isA<DioException>()
              .having((e) => e.response?.statusCode, 'statusCode', 503)
              .having(
                (e) => e.error,
                'error',
                isA<ApiException>()
                    .having((a) => a.statusCode, 'statusCode', 503),
              ),
        ),
      );
      expect(attempts, 3); // 1 original + 2 retries
    });

    test('does not retry non-retryable 4xx errors', () async {
      var attempts = 0;
      final client = _clientWithFake((attempt) {
        attempts = attempt;
        return _jsonResponse(404);
      });

      await expectLater(client.dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
      expect(attempts, 1);
    });

    test('respects the noRetry extra flag', () async {
      var attempts = 0;
      final client = _clientWithFake((attempt) {
        attempts = attempt;
        return _jsonResponse(503);
      });

      await expectLater(
        client.dio.get<dynamic>(
          '/x',
          options: Options(extra: {RetryInterceptor.noRetryKey: true}),
        ),
        throwsA(isA<DioException>()),
      );
      expect(attempts, 1);
    });

    test('retries connection timeouts', () async {
      var attempts = 0;
      final client = _clientWithFake((attempt) {
        attempts = attempt;
        if (attempt == 1) {
          throw DioException(
            requestOptions: RequestOptions(path: '/x'),
            type: DioExceptionType.connectionTimeout,
            message: 'timed out',
          );
        }
        return _jsonResponse(200);
      });

      final response = await client.dio.get<dynamic>('/x');

      expect(response.statusCode, 200);
      expect(attempts, 2);
    });
  });

  group('ErrorNormalizingInterceptor', () {
    test('maps timeouts to TimeoutException', () async {
      final dio = Dio();
      dio.interceptors.add(ErrorNormalizingInterceptor());
      dio.httpClientAdapter = _FakeHttpAdapter(
        (_) => throw DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionTimeout,
          message: 'timed out',
        ),
      );

      await expectLater(
        dio.get<dynamic>('/x'),
        throwsA(
          isA<DioException>()
              .having((e) => e.error, 'error', isA<TimeoutException>()),
        ),
      );
    });

    test('maps 5xx responses to ApiException with statusCode', () async {
      final dio = Dio();
      dio.interceptors.add(ErrorNormalizingInterceptor());
      dio.httpClientAdapter = _FakeHttpAdapter(
        (_) => _jsonResponse(503, {'error': 'server exploded'}),
      );

      await expectLater(
        dio.get<dynamic>('/x'),
        throwsA(
          isA<DioException>()
              .having((e) => e.response?.statusCode, 'statusCode', 503)
              .having(
                (e) => e.error,
                'error',
                isA<ApiException>()
                    .having((a) => a.statusCode, 'statusCode', 503),
              ),
        ),
      );
    });
  });

  group('JsonParsingInterceptor', () {
    test('decodes raw JSON string bodies into maps', () async {
      final dio = Dio();
      dio.interceptors.add(JsonParsingInterceptor());
      dio.httpClientAdapter = _FakeHttpAdapter(
        (_) => ResponseBody.fromString(
          '{"name":"paratha","tags":["flatbread"]}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.textPlainContentType],
          },
        ),
      );

      final response = await dio.get<dynamic>(
        '/x',
        options: Options(responseType: ResponseType.plain),
      );

      expect(response.data, {'name': 'paratha', 'tags': ['flatbread']});
    });

    test('leaves non-JSON string bodies untouched', () async {
      final dio = Dio();
      dio.interceptors.add(JsonParsingInterceptor());
      dio.httpClientAdapter = _FakeHttpAdapter(
        (_) => ResponseBody.fromString(
          'hello plain text',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.textPlainContentType],
          },
        ),
      );

      final response = await dio.get<dynamic>(
        '/x',
        options: Options(responseType: ResponseType.plain),
      );

      expect(response.data, 'hello plain text');
    });
  });
}