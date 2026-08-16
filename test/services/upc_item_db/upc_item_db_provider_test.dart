import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/upc_item_db/upc_item_db_provider.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Map<String, dynamic> data) =>
    ResponseBody.fromString(
      json.encode(data),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

UpcItemDbProvider _provider(ResponseBody Function(RequestOptions) handler) {
  final dio = Dio()..httpClientAdapter = _FakeAdapter(handler);
  return UpcItemDbProvider(dio);
}

const _item = {
  'ean': '0041631000564',
  'upc': '041631000564',
  'title': 'Swan Potato Starch Flour 12 oz',
  'brand': 'Noon Hour Food Products',
  'category': 'Food > Cooking & Baking Ingredients > Flour',
  'images': [
    'https://example.com/img1.jpg',
    'https://example.com/img2.jpg',
  ],
};

void main() {
  group('UpcItemDbProvider.lookupBarcode', () {
    test('maps a full item payload to Product', () async {
      RequestOptions? captured;
      final provider = _provider((options) {
        captured = options;
        return _json(200, {
          'code': 'OK',
          'total': 1,
          'items': [_item],
        });
      });

      final result = await provider.lookupBarcode('041631000564');

      final product = (result as Success<Product>).value;
      expect(captured?.queryParameters['upc'], '041631000564');
      expect(product.barcode, '041631000564'); // requested barcode is canonical
      expect(product.name, 'Swan Potato Starch Flour 12 oz');
      expect(product.brand, 'Noon Hour Food Products');
      expect(product.imageUrl, 'https://example.com/img1.jpg');
      expect(product.categories, [
        'Food',
        'Cooking & Baking Ingredients',
        'Flour',
      ]);
      // Identity fields only — no nutrition/ingredients from this source.
      expect(product.nutrition, isNull);
      expect(product.ingredients, isNull);
    });

    test('rejects a stale/wrong row whose ean/upc does not match the query',
        () async {
      final provider = _provider(
        (options) => _json(200, {
          'code': 'OK',
          'total': 1,
          'items': [
            {
              'ean': '0041631000564',
              'upc': '041631000564',
              'title': 'Swan Potato Starch Flour 12 oz',
            },
          ],
        }),
      );

      final result = await provider.lookupBarcode('1080409680057');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test('returns NotFoundFailure when the code is unregistered', () async {
      final provider = _provider(
        (options) => _json(200, {'code': 'OK', 'total': 0, 'items': []}),
      );

      final result = await provider.lookupBarcode('1080409680057');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test('returns ParseFailure on a malformed item shape', () async {
      final provider = _provider(
        (options) => _json(200, {'code': 'OK', 'total': 1, 'items': ['nope']}),
      );

      final result = await provider.lookupBarcode('123');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<ParseFailure>());
    });

    test('maps an HTTP 404 to NotFoundFailure', () async {
      final provider = _provider(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          message: 'not found',
          response: Response(requestOptions: options, statusCode: 404),
          error: const ApiException('not found', statusCode: 404),
        ),
      );

      final result = await provider.lookupBarcode('123');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test('maps a bare-Dio 404 (no normalizing interceptor) to NotFoundFailure',
        () async {
      final provider = _provider(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          message: 'HTTP 404',
          response: Response(requestOptions: options, statusCode: 404),
        ),
      );

      final result = await provider.lookupBarcode('123');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test('maps network errors to NetworkFailure', () async {
      final provider = _provider(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const NetworkException('No internet connection'),
        ),
      );

      final result = await provider.lookupBarcode('123');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NetworkFailure>());
    });
  });

  group('UpcItemDbProvider.searchProduct', () {
    test('returns an empty list (trial tier has no text search)', () async {
      final provider = _provider((options) => _json(200, {}));

      final result = await provider.searchProduct('flour');

      expect(result, isA<Success<List<Product>>>());
      expect((result as Success<List<Product>>).value, isEmpty);
    });
  });
}
