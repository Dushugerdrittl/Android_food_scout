import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/data/repositories/firestore/product_repository.dart';
import 'package:scout_analysis/domain/repositories/product_data_provider.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/presentation/providers/product_lookup_providers.dart';
import 'package:scout_analysis/services/cache/local_product_cache_repository.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_providers.dart';
import 'package:scout_analysis/services/product_lookup/product_lookup_service.dart';

const _barcode = '8901058202540';

const _product = Product(barcode: _barcode, name: 'Sample Masala Noodles');

/// Presentation-path stub: overrides the two service methods the providers
/// call so the Result → value / thrown-[AppFailure] mapping is tested in
/// isolation from the offline-first pipeline itself.
class _StubLookupService extends ProductLookupService {
  _StubLookupService({
    this.lookupResult = const Failure(NotFoundFailure('not found')),
    this.searchResult = const Success(<Product>[]),
  }) : super(
         productRepository: _NoopRepository(),
         productDataProvider: _NoopProductDataProvider(),
         localCache: _NoopCache(),
       );

  Result<Product> lookupResult;
  Result<List<Product>> searchResult;
  int lookupCalls = 0;
  int searchCalls = 0;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    lookupCalls++;
    return lookupResult;
  }

  @override
  Future<Result<List<Product>>> searchProducts(String query) async {
    searchCalls++;
    return searchResult;
  }
}

class _NoopRepository implements ProductRepository {
  @override
  Future<Result<Product?>> getProduct(String barcode) async =>
      const Success(null);

  @override
  Future<Result<void>> saveProduct(Product product) async =>
      const Success(null);

  @override
  Future<Result<void>> deleteProduct(String barcode) async =>
      const Success(null);

  @override
  Future<Result<bool>> productExists(String barcode) async =>
      const Success(false);
}

class _NoopProductDataProvider implements ProductDataProvider {
  @override
  Future<Result<Product>> lookupBarcode(String barcode) async =>
      const Failure(NotFoundFailure('noop'));

  @override
  Future<Result<List<Product>>> searchProduct(String query) async =>
      const Success(<Product>[]);

  @override
  Future<bool> isHealthy() async => true;
}

class _NoopCache implements LocalProductCacheRepository {
  @override
  Future<Result<CachedProduct?>> getCached(String barcode) async =>
      const Success(null);

  @override
  Future<Result<List<Product>>> searchCached(String query) async =>
      const Success(<Product>[]);

  @override
  Future<Result<void>> cacheProduct(CachedProduct entry) async =>
      const Success(null);

  @override
  Future<Result<void>> evict(String barcode) async => const Success(null);

  @override
  Future<Result<int>> evictStale() async => const Success(0);

  @override
  Future<Result<int>> size() async => const Success(0);
}

ProviderContainer _container(ProductLookupService service) => ProviderContainer(
  overrides: [productLookupServiceProvider.overrideWithValue(service)],
);

void main() {
  group('productDetailProvider (presentation path)', () {
    test('maps a successful lookup to the product value', () async {
      final service = _StubLookupService(lookupResult: Success(_product));
      final container = _container(service);
      addTearDown(container.dispose);

      final product = await container.read(
        productDetailProvider(_barcode).future,
      );

      expect(product, _product);
      expect(service.lookupCalls, 1);
    });

    test('rethrows NotFoundFailure so consumers see an AsyncError', () async {
      final service = _StubLookupService(
        lookupResult: const Failure(NotFoundFailure('unknown barcode')),
      );
      final container = _container(service);
      addTearDown(container.dispose);

      await expectLater(
        container.read(productDetailProvider(_barcode).future),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(service.lookupCalls, 1);
    });

    test('rethrows NetworkFailure so consumers see an AsyncError', () async {
      final service = _StubLookupService(
        lookupResult: const Failure(NetworkFailure('offline')),
      );
      final container = _container(service);
      addTearDown(container.dispose);

      await expectLater(
        container.read(productDetailProvider(_barcode).future),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('productSearchProvider (presentation path)', () {
    test('short-circuits a blank query without touching the service', () async {
      final service = _StubLookupService();
      final container = _container(service);
      addTearDown(container.dispose);

      final results = await container.read(productSearchProvider('   ').future);

      expect(results, isEmpty);
      expect(service.searchCalls, 0);
    });

    test('returns the search results from the service', () async {
      final service = _StubLookupService(
        searchResult: const Success([_product]),
      );
      final container = _container(service);
      addTearDown(container.dispose);

      final results = await container.read(
        productSearchProvider('masala').future,
      );

      expect(results, [_product]);
      expect(service.searchCalls, 1);
    });

    test('rethrows the underlying search failure', () async {
      final service = _StubLookupService(
        searchResult: const Failure(ServerFailure('5xx')),
      );
      final container = _container(service);
      addTearDown(container.dispose);

      await expectLater(
        container.read(productSearchProvider('masala').future),
        throwsA(isA<ServerFailure>()),
      );
      expect(service.searchCalls, 1);
    });
  });
}
