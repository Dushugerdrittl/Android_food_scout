import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/spoonacular/spoonacular_provider.dart';
import 'package:scout_analysis/shared/enums/ingredient_source.dart';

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

SpoonacularProvider _provider(ResponseBody Function(RequestOptions) handler) {
  final dio = Dio()..httpClientAdapter = _FakeAdapter(handler);
  return SpoonacularProvider(dio, apiKey: 'secret-key');
}

const _product = {
  'id': 30004,
  'title': 'Swan Flour',
  'brands': ['Noon Hour Food Products'],
  'image': 'https://img.spoonacular.com/products/30004.jpg',
  'ingredients': [
    {'name': 'potato starch'},
    {'name': 'starch'},
  ],
  'nutrition': {
    'nutrients': [
      {'name': 'Calories', 'amount': 30, 'unit': 'cal'},
      {'name': 'Protein', 'amount': 0, 'unit': 'g'},
    ],
  },
};

void main() {
  group('SpoonacularProvider.lookupBarcode', () {
    test('maps title, brand, image and ingredients; leaves nutrition null',
        () async {
      RequestOptions? captured;
      final provider = _provider((options) {
        captured = options;
        return _json(200, _product);
      });

      final result = await provider.lookupBarcode('041631000564');

      final product = (result as Success<Product>).value;
      expect(captured?.path, '/food/products/upc/041631000564');
      expect(captured?.queryParameters['apiKey'], 'secret-key');
      expect(product.barcode, '041631000564');
      expect(product.name, 'Swan Flour');
      expect(product.brand, 'Noon Hour Food Products');
      expect(product.imageUrl, 'https://img.spoonacular.com/products/30004.jpg');
      expect(product.ingredients, isA<List<Ingredient>>());
      expect(product.ingredients!.length, 2);
      expect(product.ingredients!.first.name, 'potato starch');
      expect(product.ingredients!.first.source, IngredientSource.externalApi);
      expect(product.ingredients![1].name, 'starch');
      // Per-serving nutrition has no serving weight — never mislabel as 100g.
      expect(product.nutrition, isNull);
    });

    test('handles brands as a plain string too', () async {
      final provider = _provider((options) => _json(200, {
            ..._product,
            'brands': 'Noon Hour Food Products',
          }));

      final result = await provider.lookupBarcode('041631000564');

      expect(
        (result as Success<Product>).value.brand,
        'Noon Hour Food Products',
      );
    });

    test('returns NotFoundFailure when the title is missing or empty',
        () async {
      final provider = _provider(
        (options) => _json(200, {'id': 1, 'title': '', 'ingredients': []}),
      );

      final result = await provider.lookupBarcode('123');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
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

  group('SpoonacularProvider.searchProduct', () {
    test('returns an empty list (results carry no barcode)', () async {
      final provider = _provider((options) => _json(200, {}));

      final result = await provider.searchProduct('flour');

      expect(result, isA<Success<List<Product>>>());
      expect((result as Success<List<Product>>).value, isEmpty);
    });
  });
}
