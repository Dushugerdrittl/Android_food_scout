import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/data/repositories/firestore/product_repository.dart';
import 'package:scout_analysis/domain/repositories/product_data_provider.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/cache/local_product_cache_repository.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_outcome.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_service.dart';

class FakeProductRepository implements ProductRepository {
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

class FakeProductDataProvider implements ProductDataProvider {
  final Map<String, Product> byBarcode = {};
  final List<Product> searchResults = [];
  Result<List<Product>>? searchError;
  Result<Product>? lookupError;
  int lookupCalls = 0;
  int searchCalls = 0;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    lookupCalls++;
    if (lookupError != null) return lookupError!;
    final product = byBarcode[barcode];
    return product == null
        ? const Failure(NotFoundFailure('Unknown barcode'))
        : Success(product);
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    searchCalls++;
    if (searchError != null) return searchError!;
    return Success(searchResults);
  }

  @override
  Future<bool> isHealthy() async => true;
}

class FakeLocalCacheRepository implements LocalProductCacheRepository {
  final Map<String, CachedProduct> entries = {};
  int cacheWrites = 0;
  bool failGets = false;

  @override
  Future<Result<CachedProduct?>> getCached(String barcode) async {
    if (failGets) return const Failure(CacheFailure('box closed'));
    return Success(entries[barcode]);
  }

  @override
  Future<Result<List<Product>>> searchCached(String query) async {
    if (failGets) return const Failure(CacheFailure('box closed'));
    final term = query.toLowerCase();
    return Success(
      entries.values
          .where((entry) => entry.product.name.toLowerCase().contains(term))
          .map((entry) => entry.product)
          .toList(),
    );
  }

  @override
  Future<Result<void>> cacheProduct(CachedProduct entry) async {
    cacheWrites++;
    entries[entry.product.barcode] = entry;
    return const Success(null);
  }

  @override
  Future<Result<void>> evict(String barcode) async {
    entries.remove(barcode);
    return const Success(null);
  }

  @override
  Future<Result<int>> evictStale() async => const Success(0);

  @override
  Future<Result<int>> size() async => Success(entries.length);
}

const _barcode = '8901058000818';

const Product _remoteProduct = Product(
  barcode: _barcode,
  name: 'Maggi 2 Minute Noodles Masala',
  brand: 'Nestlé Maggi',
);

void main() {
  late FakeProductRepository firestore;
  late FakeProductDataProvider off;
  late FakeLocalCacheRepository local;
  late ProductLookupService service;

  setUp(() {
    firestore = FakeProductRepository();
    off = FakeProductDataProvider();
    local = FakeLocalCacheRepository();
    service = ProductLookupService(
      productRepository: firestore,
      productDataProvider: off,
      localCache: local,
    );
  });

  group('ProductLookupService (offline-first pipeline)', () {
    test(
      'serves a fresh on-device cache hit without touching remote layers',
      () async {
        local.entries[_barcode] = CachedProduct(
          product: _remoteProduct,
          cachedAt: DateTime.utc(2026, 8, 6),
        );

        final result = await service.lookupBarcode(_barcode);

        expect((result as Success<Product>).value, _remoteProduct);
        expect(off.lookupCalls, 0);
        expect(firestore.saveCalls, 0);
      },
    );

    test(
      'falls through on a cache miss and warms the device cache from Firestore',
      () async {
        firestore.products[_barcode] = _remoteProduct;

        final result = await service.lookupBarcode(_barcode);

        expect((result as Success<Product>).value, _remoteProduct);
        expect(off.lookupCalls, 0);
        expect(local.cacheWrites, 1); // write-through
        expect(local.entries[_barcode]?.product, _remoteProduct);
      },
    );

    test(
      'queries Open Food Facts on a full miss and persists everywhere',
      () async {
        off.byBarcode[_barcode] = _remoteProduct;

        final result = await service.lookupBarcode(_barcode);

        final product = (result as Success<Product>).value;
        expect(product.barcode, _barcode);
        expect(product.createdAt, isNotNull); // stamped
        expect(product.updatedAt, isNotNull); // stamped
        expect(firestore.saveCalls, 1);
        expect(firestore.products[_barcode], product); // persisted to Firestore
        expect(
          local.entries[_barcode]?.product,
          product,
        ); // persisted to device
      },
    );

    test('propagates a provider not-found failure', () async {
      final result = await service.lookupBarcode(_barcode);

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
      expect(local.cacheWrites, 0);
    });

    test('rejects an empty barcode without touching any layer', () async {
      final result = await service.lookupBarcode('   ');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<ValidationFailure>());
      expect(off.lookupCalls, 0);
      expect(firestore.saveCalls, 0);
    });

    test(
      'cache errors are non-fatal and fall through to the remote provider',
      () async {
        local.failGets = true;
        off.byBarcode[_barcode] = _remoteProduct;

        final result = await service.lookupBarcode(_barcode);

        expect(result, isA<Success<Product>>());
        expect((result as Success<Product>).value.barcode, _barcode);
      },
    );
  });

  group('ProductLookupService.searchProducts (offline-first search)', () {
    const cached = Product(
      barcode: '1',
      name: 'Maggi Noodles',
      brand: 'Nestlé',
    );
    const remote = Product(barcode: '2', name: 'Maggi Sauce');

    test('returns cached matches when the provider fails (offline)', () async {
      local.entries['1'] = CachedProduct(
        product: cached,
        cachedAt: DateTime.utc(2026, 8, 6),
      );
      off.searchError = const Failure(NetworkFailure('offline'));

      final result = await service.searchProducts('maggi');

      expect((result as Success<List<Product>>).value, [cached]);
      expect(off.searchCalls, 1);
    });

    test('merges cached and remote hits, de-duplicating by barcode', () async {
      local.entries['1'] = CachedProduct(
        product: cached,
        cachedAt: DateTime.utc(2026, 8, 6),
      );
      off.searchResults
        ..add(remote)
        ..add(cached); // same barcode as the cached hit

      final result = await service.searchProducts('maggi');

      final products = (result as Success<List<Product>>).value;
      expect(products.map((p) => p.barcode), ['1', '2']); // cached listed first
      expect(products.first, cached); // cached snapshot wins over remote row
    });

    test(
      'propagates the provider error when the cache has no matches',
      () async {
        off.searchError = const Failure(ServerFailure('5xx'));

        final result = await service.searchProducts('maggi');

        expect(result, isA<Failure<List<Product>>>());
        expect((result as Failure<List<Product>>).error, isA<ServerFailure>());
      },
    );

    test(
      'returns an empty list for a blank query without touching layers',
      () async {
        final result = await service.searchProducts('   ');

        expect(result, isA<Success<List<Product>>>());
        expect((result as Success<List<Product>>).value, isEmpty);
        expect(off.searchCalls, 0);
      },
    );

    test('cache errors are non-fatal during search', () async {
      local.failGets = true;
      off.searchResults.add(remote);

      final result = await service.searchProducts('maggi');

      expect((result as Success<List<Product>>).value, [remote]);
    });
  });

  group('ProductLookupService.lookupDetailed (SWR / unknown-product)', () {
    test('resolves a provider hit to ProductFound', () async {
      off.byBarcode[_barcode] = _remoteProduct;

      final result = await service.lookupDetailed(_barcode);

      expect(result, isA<Success<ProductLookupOutcome>>());
      final outcome = (result as Success<ProductLookupOutcome>).value;
      expect(outcome, isA<ProductFound>());
      final found = outcome as ProductFound;
      expect(found.product.barcode, _barcode);
      expect(found.fromCache, isFalse);
    });

    test('resolves an unknown barcode to ProductNotFound, not a Failure', () async {
      final result = await service.lookupDetailed(_barcode);

      expect(result, isA<Success<ProductLookupOutcome>>());
      final outcome = (result as Success<ProductLookupOutcome>).value;
      expect(outcome, isA<ProductNotFound>());
      expect((outcome as ProductNotFound).barcode, _barcode);
    });

    test('resolves a provider network error to ProductLookupError', () async {
      off.lookupError = const Failure(NetworkFailure('offline'));

      final result = await service.lookupDetailed(_barcode);

      expect(result, isA<Success<ProductLookupOutcome>>());
      final outcome = (result as Success<ProductLookupOutcome>).value;
      expect(outcome, isA<ProductLookupError>());
    });

    test('serves a device-cache hit immediately with fromCache=true', () async {
      const cached = Product(barcode: _barcode, name: 'Cached Masala');
      local.entries[_barcode] = CachedProduct(
        product: cached,
        cachedAt: DateTime.utc(2026, 8, 6),
      );

      final result = await service.lookupDetailed(_barcode);

      expect(result, isA<Success<ProductLookupOutcome>>());
      final outcome = (result as Success<ProductLookupOutcome>).value;
      expect(outcome, isA<ProductFound>());
      final found = outcome as ProductFound;
      expect(found.fromCache, isTrue);
      expect(found.product, cached);
    });

    test('rejects an empty barcode with ValidationFailure', () async {
      final result = await service.lookupDetailed('   ');
      expect(result, isA<Failure<ProductLookupOutcome>>());
      expect(
        (result as Failure<ProductLookupOutcome>).error,
        isA<ValidationFailure>(),
      );
    });
  });
}
