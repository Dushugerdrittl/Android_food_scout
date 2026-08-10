import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';

void main() {
  group('ApiException hierarchy', () {
    test('all five exception types exist and extend ApiException', () {
      const generic = ApiException('boom', statusCode: 502);
      const network = NetworkException('no internet');
      const timeout = TimeoutException('slow');
      const parsing = ParsingException('bad json');
      const unknown = UnknownException('weird');

      expect(generic, isA<ApiException>());
      expect(network, isA<ApiException>());
      expect(timeout, isA<ApiException>());
      expect(parsing, isA<ApiException>());
      expect(unknown, isA<ApiException>());
    });

    test('carries message, statusCode and cause', () {
      final cause = FormatException('nope');
      final exc = ApiException('failed', statusCode: 404, cause: cause);

      expect(exc.message, 'failed');
      expect(exc.statusCode, 404);
      expect(exc.cause, cause);
    });

    test('isServerError for 5xx, isClientError for 4xx', () {
      const serverError = ApiException('oops', statusCode: 503);
      const clientError = ApiException('nope', statusCode: 404);
      const noStatus = ApiException('eh');

      expect(serverError.isServerError, isTrue);
      expect(serverError.isClientError, isFalse);
      expect(clientError.isServerError, isFalse);
      expect(clientError.isClientError, isTrue);
      expect(noStatus.isServerError, isFalse);
      expect(noStatus.isClientError, isFalse);
    });

    test('toString includes type, message and HTTP code', () {
      const exc = ApiException('server exploded', statusCode: 503);
      expect(exc.toString(), 'ApiException: server exploded (HTTP 503)');

      const plain = TimeoutException('slow');
      expect(plain.toString(), 'TimeoutException: slow');
    });

    test('subtypes expose their own runtime type for switch patterns', () {
      const network = NetworkException('offline');
      const timeout = TimeoutException('slow');
      const parsing = ParsingException('bad payload');
      const unknown = UnknownException('mystery');

      bool classify(ApiException e) => switch (e) {
            NetworkException() || TimeoutException() => true,
            ParsingException() || UnknownException() => false,
            ApiException() => false,
          };

      expect(classify(network), isTrue);
      expect(classify(timeout), isTrue);
      expect(classify(parsing), isFalse);
      expect(classify(unknown), isFalse);
    });
  });
}