import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';
import 'package:scout_analysis/core/network/dio_error_mapper.dart';

void main() {
  group('mapDioError (shared provider error mapping)', () {
    DioException badResponse({
      required int statusCode,
      String message = 'boom',
      ApiException? error,
    }) {
      final options = RequestOptions(path: '/x');
      return DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        message: message,
        response: Response(requestOptions: options, statusCode: statusCode),
        error: error,
      );
    }

    test('maps a normalized NetworkException to NetworkFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
          error: const NetworkException('No internet connection'),
        ),
      );

      expect(failure, isA<NetworkFailure>());
      expect(failure.message, 'No internet connection');
    });

    test('maps a normalized TimeoutException to NetworkFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.receiveTimeout,
          error: const TimeoutException('Connection timed out'),
        ),
      );

      expect(failure, isA<NetworkFailure>());
    });

    test('maps normalized HTTP 404/410 responses to NotFoundFailure', () {
      for (final code in [404, 410]) {
        final failure = mapDioError(
          badResponse(
            statusCode: code,
            error: ApiException('gone', statusCode: code),
          ),
        );

        expect(failure, isA<NotFoundFailure>(), reason: 'status $code');
      }
    });

    test('maps other HTTP statuses to ServerFailure', () {
      final failure = mapDioError(
        badResponse(
          statusCode: 503,
          error: const ApiException('unavailable', statusCode: 503),
        ),
      );

      expect(failure, isA<ServerFailure>());
    });

    test('falls back to status-code checks for a bare Dio 404', () {
      final failure = mapDioError(badResponse(statusCode: 404));

      expect(failure, isA<NotFoundFailure>());
    });

    test('falls back to exception-type checks for a bare connection error', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(failure, isA<NetworkFailure>());
    });

    test('falls back to ServerFailure for a bare 5xx', () {
      final failure = mapDioError(badResponse(statusCode: 500));

      expect(failure, isA<ServerFailure>());
    });
  });
}
