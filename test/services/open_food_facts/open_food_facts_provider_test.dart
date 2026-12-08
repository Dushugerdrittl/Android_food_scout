import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/services/open_food_facts/open_food_facts_provider.dart';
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
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

OpenFoodFactsProvider _provider(ResponseBody Function(RequestOptions) handler) {
  final dio = Dio()..httpClientAdapter = _FakeAdapter(handler);
  return OpenFoodFactsProvider(dio);
}

const _offProduct = {
  'status': 1,
  'product': {
    'code': '8901058202540',
    'product_name': 'Maggi 2 Minute Noodles Masala',
    'brands': 'Nestlé Maggi',
    'image_front_url': 'https://example.com/front.png',
    'ingredients': [
      {'text': 'noodles'},
      {'text': 'spices'},
    ],
    'categories_tags': ['en:instant-noodles', 'en:snacks'],
    'countries_tags': ['en:india'],
    'created_datetime': '2020-01-02T03:04:05Z',
    'last_modified_t': 1700000000,
    'nutriments': {
      'energy-kcal_100g': 375,
      'proteins_100g': 8.5,
      'fat_100g': 12.3,
      'saturated-fat_100g': 6.0,
      'carbohydrates_100g': 55,
      'sugars_100g': 3.2,
      'fiber_100g': 2.1,
      'sodium_100g': 0.45,
      'serving_size': '1 packet (50 g)',
    },
  },
};

void main() {
  group('lookupBarcode', () {
    test('maps a full OFF payload to Product', () async {
      final provider = _provider((options) => _json(200, _offProduct));

      final result = await provider.lookupBarcode('8901058202540');

      expect(result, isA<Success>());
      final product = (result as Success).value;
      expect(product.barcode, '8901058202540');
      expect(product.name, 'Maggi 2 Minute Noodles Masala');
      expect(product.brand, 'Nestlé Maggi');
      expect(product.imageUrl, 'https://example.com/front.png');
      expect(product.ingredients, isA<List<Ingredient>>());
      expect(product.ingredients!.length, 2);
      expect(product.ingredients!.first.name, 'noodles');
      expect(product.ingredients!.first.source, IngredientSource.openFoodFacts);
      expect(product.ingredients![1].name, 'spices');
      expect(product.categories, ['instant-noodles', 'snacks']);
      expect(product.country, 'india');
      // sodium g→mg
      expect(product.nutrition?.sodium, closeTo(450, 0.001));
      expect(product.nutrition?.calories, 375);
      expect(product.nutrition?.servingSize, '1 packet (50 g)');
      expect(product.createdAt, DateTime.utc(2020, 1, 2, 3, 4, 5));
      expect(product.updatedAt, DateTime.utc(2023, 11, 14, 22, 13, 20));
    });

    test(
      'does not use a non-normalized energy value as per-100 g data',
      () async {
        final productJson = Map<String, dynamic>.from(
          _offProduct['product'] as Map,
        );
        final nutriments = Map<String, dynamic>.from(
          productJson['nutriments'] as Map,
        )..remove('energy-kcal_100g');
        nutriments['energy-kcal_value'] = 375;
        productJson['nutriments'] = nutriments;

        final provider = _provider(
          (options) => _json(200, {'status': 1, 'product': productJson}),
        );
        final result = await provider.lookupBarcode('8901058202540');

        expect(result, isA<Success>());
        expect((result as Success).value.nutrition?.calories, isNull);
      },
    );

    test('returns NotFoundFailure when OFF status is 0', () async {
      final provider = _provider(
        (options) => _json(200, {'status': 0, 'product': {}}),
      );

      final result = await provider.lookupBarcode('0000000000000');

      expect(result, isA<Failure>());
      expect((result as Failure).error, isA<NotFoundFailure>());
    });

    test('returns NotFoundFailure on HTTP 404', () async {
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

      expect(result, isA<Failure>());
      expect((result as Failure).error, isA<NotFoundFailure>());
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

      expect(result, isA<Failure>());
      expect((result as Failure).error, isA<NetworkFailure>());
    });

    test('maps 5xx to ServerFailure', () async {
      final provider = _provider(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          message: 'server exploded',
          response: Response(requestOptions: options, statusCode: 503),
          error: const ApiException('server exploded', statusCode: 503),
        ),
      );

      final result = await provider.lookupBarcode('123');

      expect(result, isA<Failure>());
      expect((result as Failure).error, isA<ServerFailure>());
    });

    test('falls back to name when only generic_name present', () async {
      final provider = _provider(
        (options) => _json(200, {
          'status': 1,
          'product': {'code': '1', 'generic_name': 'Plain Noodles'},
        }),
      );

      final result = await provider.lookupBarcode('1');

      expect((result as Success).value.name, 'Plain Noodles');
    });

    test('uses ingredients_text split when structured list absent', () async {
      final provider = _provider(
        (options) => _json(200, {
          'status': 1,
          'product': {
            'code': '1',
            'product_name': 'X',
            'ingredients_text': 'wheat, salt, oil',
          },
        }),
      );

      final result = await provider.lookupBarcode('1');

      final product = (result as Success).value;
      expect(product.ingredients, isA<List<Ingredient>>());
      expect(product.ingredients!.length, 3);
      expect(product.ingredients![0].name, 'wheat');
      expect(product.ingredients![0].source, IngredientSource.openFoodFacts);
      expect(product.ingredients![1].name, 'salt');
      expect(product.ingredients![2].name, 'oil');
    });

    test(
      'passes noRetry on requests when configured as a chain link',
      () async {
        RequestOptions? captured;
        final dio = Dio()
          ..httpClientAdapter = _FakeAdapter((options) {
            captured = options;
            return _json(200, _offProduct);
          });
        final provider = OpenFoodFactsProvider(dio, noRetry: true);

        final result = await provider.lookupBarcode('8901058202540');

        expect(result, isA<Success>());
        expect(captured?.extra['noRetry'], isTrue);
      },
    );

    test('leaves retries enabled by default', () async {
      RequestOptions? captured;
      final dio = Dio()
        ..httpClientAdapter = _FakeAdapter((options) {
          captured = options;
          return _json(200, _offProduct);
        });
      final provider = OpenFoodFactsProvider(dio);

      await provider.lookupBarcode('8901058202540');

      expect(captured?.extra['noRetry'], isNot(true));
    });
  });

  group('searchProduct', () {
    test('returns mapped product list with correct query', () async {
      RequestOptions? captured;
      final provider = _provider((options) {
        captured = options;
        return _json(200, {
          'products': [
            {'code': '1', 'product_name': 'Alpha'},
            {'code': '2', 'product_name': 'Beta'},
          ],
        });
      });

      final result = await provider.searchProduct('noodles');

      expect((result as Success).value.length, 2);
      expect(captured?.queryParameters['search_terms'], 'noodles');
      expect(captured?.queryParameters['json'], '1');
    });

    test('returns empty list when no products key', () async {
      final provider = _provider((options) => _json(200, {'count': 0}));

      final result = await provider.searchProduct('zzz');

      expect(result, isA<Success>());
      expect((result as Success).value, isEmpty);
    });
  });
}
