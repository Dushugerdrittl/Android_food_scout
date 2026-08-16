import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/domain/repositories/product_data_provider.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/product_lookup/chained_product_data_provider.dart';

class _FakeProvider implements ProductDataProvider {
  _FakeProvider(this._lookupResults, {this.searchResults = const <Product>[]});

  final List<Result<Product>> _lookupResults;
  final List<Product> searchResults;
  int lookupCalls = 0;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    lookupCalls++;
    return _lookupResults[(lookupCalls - 1) % _lookupResults.length];
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async =>
      Success(searchResults);

  @override
  Future<bool> isHealthy() async => true;
}

const _product = Product(barcode: '1', name: 'One');

void main() {
  group('ChainedProductDataProvider.lookupBarcode', () {
    test('returns the first provider success and stops the chain', () async {
      final off = _FakeProvider([Success(_product)]);
      final fallback = _FakeProvider([Success(_product)]);

      final result = await ChainedProductDataProvider([off, fallback])
          .lookupBarcode('1');

      expect((result as Success<Product>).value, _product);
      expect(off.lookupCalls, 1);
      expect(fallback.lookupCalls, 0);
    });

    test('falls through to the next provider on a miss', () async {
      final off =
          _FakeProvider([const Failure(NotFoundFailure('missing on OFF'))]);
      final fallback = _FakeProvider([Success(_product)]);

      final result = await ChainedProductDataProvider([off, fallback])
          .lookupBarcode('1');

      expect((result as Success<Product>).value, _product);
      expect(off.lookupCalls, 1);
      expect(fallback.lookupCalls, 1);
    });

    test('keeps trying after a hard error so an outage is not fatal',
        () async {
      final off = _FakeProvider([const Failure(NetworkFailure('offline'))]);
      final fallback = _FakeProvider([Success(_product)]);

      final result = await ChainedProductDataProvider([off, fallback])
          .lookupBarcode('1');

      expect((result as Success<Product>).value, _product);
    });

    test('returns NotFoundFailure when every provider misses', () async {
      final off =
          _FakeProvider([const Failure(NotFoundFailure('missing on OFF'))]);
      final fallback =
          _FakeProvider([const Failure(NotFoundFailure('missing on DB'))]);

      final result = await ChainedProductDataProvider([off, fallback])
          .lookupBarcode('1');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test('surfaces the first hard error only when all providers fail',
        () async {
      final off = _FakeProvider([const Failure(NetworkFailure('offline'))]);
      final fallback = _FakeProvider([const Failure(ServerFailure('5xx'))]);

      final result = await ChainedProductDataProvider([off, fallback])
          .lookupBarcode('1');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NetworkFailure>());
    });

    test('best-effort fallback errors never surface (clean not-found)',
        () async {
      final off =
          _FakeProvider([const Failure(NotFoundFailure('missing on OFF'))]);
      final throttled =
          _FakeProvider([const Failure(ServerFailure('429 rate limited'))]);

      final result = await ChainedProductDataProvider(
        [off, throttled],
        bestEffort: {throttled},
      ).lookupBarcode('1');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NotFoundFailure>());
    });

    test('primary provider errors still surface despite best-effort fallbacks',
        () async {
      final off = _FakeProvider([const Failure(NetworkFailure('offline'))]);
      final throttled =
          _FakeProvider([const Failure(ServerFailure('429 rate limited'))]);

      final result = await ChainedProductDataProvider(
        [off, throttled],
        bestEffort: {throttled},
      ).lookupBarcode('1');

      expect(result, isA<Failure<Product>>());
      expect((result as Failure<Product>).error, isA<NetworkFailure>());
    });
  });

  group('ChainedProductDataProvider.searchProduct', () {
    test('merges and de-duplicates results across providers', () async {
      final a = _FakeProvider(
        const [],
        searchResults: const [_product],
      );
      final b = _FakeProvider(
        const [],
        searchResults: const [_product, Product(barcode: '2', name: 'Two')],
      );

      final result =
          await ChainedProductDataProvider([a, b]).searchProduct('query');

      final products = (result as Success<List<Product>>).value;
      expect(products.map((p) => p.barcode), ['1', '2']);
    });

    test('returns an empty list when no provider answers', () async {
      final a = _FakeProvider(const [], searchResults: const []);
      final b = _FakeProvider(const [], searchResults: const []);

      final result =
          await ChainedProductDataProvider([a, b]).searchProduct('query');

      expect(result, isA<Success<List<Product>>>());
      expect((result as Success<List<Product>>).value, isEmpty);
    });
  });
}
