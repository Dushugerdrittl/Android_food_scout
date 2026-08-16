import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/network/api_exceptions.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/data/repositories/firestore/product_repository.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/cache/key_value_store.dart';
import 'package:scout_analysis/services/cache/local_product_cache_repository.dart';
import 'package:scout_analysis/services/cache/product_cache_policy.dart';
import 'package:scout_analysis/services/open_food_facts/open_food_facts_provider.dart';
import 'package:scout_analysis/services/product_lookup/chained_product_data_provider.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_service.dart';
import 'package:scout_analysis/services/spoonacular/spoonacular_provider.dart';
import 'package:scout_analysis/services/upc_item_db/upc_item_db_provider.dart';

const _barcode = '8901058000818';

/// Fake HTTP adapter that counts requests and delegates to a swappable handler.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  ResponseBody Function(RequestOptions options) handler;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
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

/// In-memory stand-in for the Firestore `products/{barcode}` repository.
class _InMemoryProductRepository implements ProductRepository {
  final Map<String, Product> products = {};
  int saveCalls = 0;

  @override
  Future<Result<Product?>> getProduct(String barcode) async =>
      Success(products[barcode]);

  @override
  Future<Result<void>> saveProduct(Product product) async {
    saveCalls++;
    products[product.barcode] = product;
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteProduct(String barcode) async {
    products.remove(barcode);
    return const Success(null);
  }

  @override
  Future<Result<bool>> productExists(String barcode) async =>
      Success(products.containsKey(barcode));
}

/// In-memory stand-in for the Hive products box.
class _InMemoryStore implements KeyValueStore<Map<String, dynamic>> {
  final Map<String, Map<String, dynamic>> _data = {};

  @override
  Future<void> clear() async => _data.clear();

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, dynamic>?> get(String key) async => _data[key];

  @override
  Future<List<String>> keys() async => _data.keys.toList();

  @override
  Future<int> length() async => _data.length;

  @override
  Future<void> put(String key, Map<String, dynamic> value) async {
    _data[key] = Map<String, dynamic>.from(value);
  }

  @override
  Future<List<Map<String, dynamic>>> values() async =>
      _data.values.map(Map<String, dynamic>.from).toList();
}

/// A real Open Food Facts response for a registered barcode.
final Map<String, dynamic> _offProductJson = {
  'status': 1,
  'product': {
    'product_name': 'Maggi 2 Minute Noodles Masala',
    'brands': 'Nestlé Maggi',
    'image_front_url': 'https://img.example/maggi.jpg',
    'ingredients': [
      {'text': 'Wheat flour'},
      {'text': 'Palm oil'},
    ],
    'nutriments': {
      'energy-kcal_100g': 380,
      'proteins_100g': 8,
      'fat_100g': 14,
      'saturated-fat_100g': 6,
      'carbohydrates_100g': 55,
      'sugars_100g': 5,
      'fiber_100g': 2,
      'sodium_100g': 1.32,
    },
    'categories_tags': ['en:instant-noodles'],
    'countries_tags': ['en:india'],
  },
};

/// A real Spoonacular product payload (per-serving nutrition, no serving
/// weight — intentionally left unmapped by the provider).
final Map<String, dynamic> _spoonProductJson = {
  'id': 30004,
  'title': 'Swan Flour',
  'brands': ['Noon Hour Food Products'],
  'image': 'https://img.spoonacular.com/products/30004.jpg',
  'ingredients': [
    {'name': 'potato starch'},
    {'name': 'starch'},
  ],
};

/// A real UPCItemDB row (identity fields only).
final Map<String, dynamic> _upcItemJson = {
  'items': [
    {
      'ean': _barcode,
      'title': 'Parle-G Gold',
      'brand': 'Parle',
      'images': ['https://img.example/parle-g.jpg'],
      'category': 'Food > Biscuits > Cookies',
    },
  ],
};

void main() {
  late _RecordingAdapter offAdapter;
  late _RecordingAdapter spoonAdapter;
  late _RecordingAdapter upcAdapter;
  late ProductLookupService service;
  late _InMemoryProductRepository firestore;
  late HiveLocalProductCacheRepository deviceCache;
  final now = DateTime.utc(2026, 8, 6, 12);

  setUp(() {
    // Every source starts as a clean miss (HTTP 404) unless a test rewires it.
    offAdapter = _RecordingAdapter((options) => _json(404, const {}));
    spoonAdapter = _RecordingAdapter((options) => _json(404, const {}));
    upcAdapter = _RecordingAdapter((options) => _json(404, const {}));
    final off = OpenFoodFactsProvider(
      Dio()..httpClientAdapter = offAdapter,
      noRetry: true,
    );
    final spoon = SpoonacularProvider(
      Dio()..httpClientAdapter = spoonAdapter,
      apiKey: 'test-key',
      noRetry: true,
    );
    final upc = UpcItemDbProvider(
      Dio()..httpClientAdapter = upcAdapter,
      noRetry: true,
    );
    // Production assembly (product_lookup_providers.dart): OFF is authoritative;
    // Spoonacular and UPCItemDB are best-effort (results only, never errors).
    final chain = ChainedProductDataProvider(
      [off, spoon, upc],
      bestEffort: {spoon, upc},
    );
    firestore = _InMemoryProductRepository();
    deviceCache = HiveLocalProductCacheRepository(
      store: _InMemoryStore(),
      policy: ProductCachePolicy(now: () => now),
    );
    service = ProductLookupService(
      productRepository: firestore,
      productDataProvider: chain,
      localCache: deviceCache,
    );
  });

  group('offline-first lookup pipeline (device cache → Firestore → chain)', () {
    test('resolves from Open Food Facts and persists to both layers', () async {
      offAdapter.handler = (options) => _json(200, _offProductJson);

      final result = await service.lookupBarcode(_barcode);

      final product = (result as Success<Product>).value;
      expect(product.barcode, _barcode);
      expect(product.name, 'Maggi 2 Minute Noodles Masala');
      expect(product.brand, 'Nestlé Maggi');
      expect(product.nutrition?.calories, 380);
      expect(product.nutrition?.sodium, 1320); // OFF g → mg conversion
      expect(product.createdAt, isNotNull); // stamped on remote lookup
      expect(product.updatedAt, isNotNull);
      expect(firestore.products[_barcode]?.barcode, _barcode); // Firestore
      final cached = await deviceCache.getCached(_barcode);
      expect(
        (cached as Success<CachedProduct?>).value?.product.barcode,
        _barcode,
      );
      expect(offAdapter.calls, 1);
      expect(spoonAdapter.calls, 0); // chain stopped at OFF
      expect(upcAdapter.calls, 0);
    });

    test('serves a device-cache hit without touching the network', () async {
      final cached = Product(barcode: _barcode, name: 'Cached Noodles');
      await deviceCache.cacheProduct(
        CachedProduct(product: cached, cachedAt: now),
      );

      final result = await service.lookupBarcode(_barcode);

      expect((result as Success<Product>).value, cached);
      expect(offAdapter.calls, 0);
      expect(spoonAdapter.calls, 0);
      expect(upcAdapter.calls, 0);
      expect(firestore.saveCalls, 0);
    });

    test('serves a Firestore hit and warms the device cache without touching '
        'the network', () async {
      final synced = Product(barcode: _barcode, name: 'Synced Noodles');
      firestore.products[_barcode] = synced;

      final result = await service.lookupBarcode(_barcode);

      expect((result as Success<Product>).value, synced);
      expect(offAdapter.calls, 0);
      final cached = await deviceCache.getCached(_barcode);
      expect((cached as Success<CachedProduct?>).value?.product, synced);
    });

    test('falls through OFF → Spoonacular and returns the first hit', () async {
      spoonAdapter.handler = (options) => _json(200, _spoonProductJson);

      final result = await service.lookupBarcode(_barcode);

      final product = (result as Success<Product>).value;
      expect(product.name, 'Swan Flour');
      expect(product.brand, 'Noon Hour Food Products');
      expect(product.nutrition, isNull); // per-serving nutrition never mapped
      expect(spoonAdapter.calls, 1);
      expect(upcAdapter.calls, 0);
      expect(firestore.products[_barcode]?.name, 'Swan Flour'); // persisted
    });

    test('falls through to UPCItemDB when the richer sources miss', () async {
      upcAdapter.handler = (options) => _json(200, _upcItemJson);

      final result = await service.lookupBarcode(_barcode);

      final product = (result as Success<Product>).value;
      expect(product.name, 'Parle-G Gold');
      expect(product.brand, 'Parle');
      expect(product.nutrition, isNull);
      expect(upcAdapter.calls, 1);
      expect(firestore.products[_barcode]?.name, 'Parle-G Gold');
    });

    test('returns NotFoundFailure when every source misses and persists '
        'nothing', () async {
      final result = await service.lookupBarcode(_barcode);

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
      expect(firestore.saveCalls, 0);
      expect((await deviceCache.size() as Success<int>).value, 0);
    });

    test('best-effort fallback outages degrade to a clean not-found', () async {
      // OFF says "not found"; Spoonacular + UPCItemDB are down (5xx) — their
      // errors must never surface, so the app shows a clean not-found instead
      // of a server error.
      spoonAdapter.handler = (options) => _json(500, {'error': 'rate limited'});
      upcAdapter.handler = (options) => _json(500, {'error': 'rate limited'});

      final result = await service.lookupBarcode(_barcode);

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test(
      'an outage on Open Food Facts still surfaces as NetworkFailure',
      () async {
        DioException offline(RequestOptions options) => DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const NetworkException('No internet connection'),
        );
        offAdapter.handler = (options) => throw offline(options);
        spoonAdapter.handler = (options) => throw offline(options);
        upcAdapter.handler = (options) => throw offline(options);

        final result = await service.lookupBarcode(_barcode);

        expect(result, isA<Failure<Product>>());
        expect((result as Failure<Product>).error, isA<NetworkFailure>());
      },
    );
  });

  group('offline-first search (device cache + chain)', () {
    test(
      'merges device-cache hits with OFF results, de-duplicated by barcode',
      () async {
        const cached = Product(barcode: '1111111111111', name: 'Maggi Noodles');
        await deviceCache.cacheProduct(
          CachedProduct(product: cached, cachedAt: now),
        );
        offAdapter.handler = (options) => _json(200, {
          'products': [
            {'code': _barcode, 'product_name': 'Maggi Masala Noodles'},
          ],
        });

        final result = await service.searchProducts('maggi');

        final products = (result as Success<List<Product>>).value;
        // Cached matches are listed first; remote rows are merged in.
        expect(products.map((p) => p.barcode), ['1111111111111', _barcode]);
        expect(products.first.name, 'Maggi Noodles');
        expect(offAdapter.calls, 1);
        // Spoonacular/UPCItemDB expose no HTTP search endpoint — their search
        // methods short-circuit without a network round-trip.
        expect(spoonAdapter.calls, 0);
        expect(upcAdapter.calls, 0);
      },
    );
  });
}
