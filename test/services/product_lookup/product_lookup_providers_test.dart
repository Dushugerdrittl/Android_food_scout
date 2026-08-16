import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/data/repositories/firestore/product_repository.dart';
import 'package:scout_analysis/domain/repositories/product_data_provider.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/cache/local_product_cache_repository.dart';
import 'package:scout_analysis/services/cache/offline_cache_providers.dart';
import 'package:scout_analysis/services/open_food_facts/open_food_facts_providers.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_providers.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_service.dart';
import 'package:scout_analysis/services/spoonacular/spoonacular_providers.dart';
import 'package:scout_analysis/services/upc_item_db/upc_item_db_providers.dart';

const _barcode = '8901058000818';

const _offProduct = Product(barcode: _barcode, name: 'OFF Product');
const _spoonProduct = Product(barcode: _barcode, name: 'Spoonacular Product');
const _upcProduct = Product(barcode: _barcode, name: 'UPCItemDB Product');

// Distinct barcodes so the search merge de-duplication keeps every source's
// contribution in the result (the chain merges by barcode).
const _searchOff = Product(barcode: '1', name: 'OFF Search Hit');
const _searchSpoon = Product(barcode: '2', name: 'Spoonacular Search Hit');
const _searchUpc = Product(barcode: '3', name: 'UPCItemDB Search Hit');

/// Records whether it was consulted and returns a fixed, configurable result.
class _StubSource implements ProductDataProvider {
  _StubSource(
    this.label, {
    Result<Product>? lookup,
    this.searchResults = const [],
  }) : lookup = lookup ?? Failure(NotFoundFailure('miss on $label'));

  final String label;
  Result<Product> lookup;
  List<Product> searchResults;
  int lookupCalls = 0;
  int searchCalls = 0;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    lookupCalls++;
    return lookup;
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    searchCalls++;
    return Success(searchResults);
  }

  @override
  Future<bool> isHealthy() async => true;
}

ProviderContainer _chainContainer({
  required _StubSource off,
  required _StubSource upc,
  _StubSource? spoon,
}) {
  return ProviderContainer(
    overrides: [
      openFoodFactsProductDataProvider.overrideWithValue(off),
      upcItemDbProductDataProvider.overrideWithValue(upc),
      // Production returns null when SPOONACULAR_API_KEY is absent; tests
      // reproduce both the keyless (null) and keyed (present) branches.
      spoonacularProductDataProvider.overrideWithValue(spoon),
    ],
  );
}

class _FakeProductRepository implements ProductRepository {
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

class _FakeLocalCacheRepository implements LocalProductCacheRepository {
  int cacheWrites = 0;

  @override
  Future<Result<CachedProduct?>> getCached(String barcode) async =>
      const Success(null);

  @override
  Future<Result<List<Product>>> searchCached(String query) async =>
      const Success([]);

  @override
  Future<Result<void>> cacheProduct(CachedProduct entry) async {
    cacheWrites++;
    return const Success(null);
  }

  @override
  Future<Result<void>> evict(String barcode) async => const Success(null);

  @override
  Future<Result<int>> evictStale() async => const Success(0);

  @override
  Future<Result<int>> size() async => const Success(0);
}

void main() {
  group('productDataProvider (fallback chain wiring)', () {
    test(
      'skips Spoonacular entirely when its provider is null (keyless)',
      () async {
        final off = _StubSource(
          'off',
          lookup: const Failure(NotFoundFailure('miss')),
        );
        final upc = _StubSource('upc', lookup: Success(_upcProduct));
        final container = _chainContainer(off: off, upc: upc, spoon: null);
        addTearDown(container.dispose);

        final result = await container
            .read(productDataProvider)
            .lookupBarcode(_barcode);

        expect((result as Success<Product>).value, _upcProduct);
        expect(off.lookupCalls, 1);
        expect(upc.lookupCalls, 1);
      },
    );

    test(
      'inserts Spoonacular between OFF and UPCItemDB when configured',
      () async {
        final off = _StubSource(
          'off',
          lookup: const Failure(NotFoundFailure('miss')),
        );
        final spoon = _StubSource('spoon', lookup: Success(_spoonProduct));
        final upc = _StubSource('upc', lookup: Success(_upcProduct));
        final container = _chainContainer(off: off, upc: upc, spoon: spoon);
        addTearDown(container.dispose);

        final result = await container
            .read(productDataProvider)
            .lookupBarcode(_barcode);

        // Spoonacular is tried before UPCItemDB and its hit wins.
        expect((result as Success<Product>).value, _spoonProduct);
        expect(spoon.lookupCalls, 1);
        expect(upc.lookupCalls, 0);
      },
    );

    test('falls through a Spoonacular miss to UPCItemDB', () async {
      final off = _StubSource(
        'off',
        lookup: const Failure(NotFoundFailure('miss')),
      );
      final spoon = _StubSource(
        'spoon',
        lookup: const Failure(NotFoundFailure('miss')),
      );
      final upc = _StubSource('upc', lookup: Success(_upcProduct));
      final container = _chainContainer(off: off, upc: upc, spoon: spoon);
      addTearDown(container.dispose);

      final result = await container
          .read(productDataProvider)
          .lookupBarcode(_barcode);

      expect((result as Success<Product>).value, _upcProduct);
      expect(off.lookupCalls, 1);
      expect(spoon.lookupCalls, 1);
      expect(upc.lookupCalls, 1);
    });

    test(
      'best-effort fallback errors never surface (clean not-found)',
      () async {
        final off = _StubSource(
          'off',
          lookup: const Failure(NotFoundFailure('miss')),
        );
        final spoon = _StubSource(
          'spoon',
          lookup: const Failure(ServerFailure('429 rate limited')),
        );
        final upc = _StubSource(
          'upc',
          lookup: const Failure(ServerFailure('429 rate limited')),
        );
        final container = _chainContainer(off: off, upc: upc, spoon: spoon);
        addTearDown(container.dispose);

        final result = await container
            .read(productDataProvider)
            .lookupBarcode(_barcode);

        // Spoonacular + UPCItemDB are best-effort: their 5xx errors degrade to
        // a clean "not found" instead of surfacing a server error.
        expect(result, isA<Failure<Product>>());
        expect((result as Failure<Product>).error, isA<NotFoundFailure>());
      },
    );

    test(
      'Open Food Facts hard errors still surface when every source fails',
      () async {
        final off = _StubSource(
          'off',
          lookup: const Failure(NetworkFailure('offline')),
        );
        final spoon = _StubSource(
          'spoon',
          lookup: const Failure(NotFoundFailure('miss')),
        );
        final upc = _StubSource(
          'upc',
          lookup: const Failure(NotFoundFailure('miss')),
        );
        final container = _chainContainer(off: off, upc: upc, spoon: spoon);
        addTearDown(container.dispose);

        final result = await container
            .read(productDataProvider)
            .lookupBarcode(_barcode);

        expect(result, isA<Failure<Product>>());
        expect((result as Failure<Product>).error, isA<NetworkFailure>());
      },
    );

    test(
      'search consults every configured source, Spoonacular included',
      () async {
        final off = _StubSource('off', searchResults: const [_searchOff]);
        final spoon = _StubSource(
          'spoon',
          searchResults: const [_searchSpoon],
        );
        final upc = _StubSource('upc', searchResults: const [_searchUpc]);
        final container = _chainContainer(off: off, upc: upc, spoon: spoon);
        addTearDown(container.dispose);

        final result = await container
            .read(productDataProvider)
            .searchProduct('noodles');

        final products = (result as Success<List<Product>>).value;
        expect(
          products.map((p) => p.barcode),
          containsAll(['1', '2', '3']),
        );
        expect(off.searchCalls, 1);
        expect(spoon.searchCalls, 1);
        expect(upc.searchCalls, 1);
      },
    );
  });

  group('productLookupServiceProvider (wiring)', () {
    test('builds the offline-first service and routes a full miss through '
        'the chain into both persistence layers', () async {
      final repo = _FakeProductRepository();
      final chain = _StubSource('chain', lookup: Success(_offProduct));
      final cache = _FakeLocalCacheRepository();
      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(repo),
          productDataProvider.overrideWithValue(chain),
          localProductCacheRepositoryProvider.overrideWithValue(cache),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(productLookupServiceProvider);
      expect(service, isA<ProductLookupService>());

      final result = await service.lookupBarcode(_barcode);

      expect(result, isA<Success<Product>>());
      // The service stamps timestamps on a remote hit, so compare identity
      // fields rather than full product equality.
      final stamped = (result as Success<Product>).value;
      expect(stamped.barcode, _barcode);
      expect(stamped.createdAt, isNotNull);
      expect(chain.lookupCalls, 1);
      expect(repo.saveCalls, 1); // persisted to Firestore
      expect(cache.cacheWrites, 1); // and the device cache
    });
  });
}
