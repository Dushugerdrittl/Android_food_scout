import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/product.dart';

/// Composes multiple [ProductDataProvider]s into a single fallback chain.
///
/// Barcode lookups try each provider in order:
/// - the first `Success` wins and is returned immediately;
/// - a [NotFoundFailure] moves on to the next provider;
/// - hard failures (network/server/parse) are recorded and the chain still
///   continues — a downstream provider can answer during an outage.
///
/// **Best-effort providers** (see [bestEffort]) contribute *results* but never
/// *errors*: their failures are swallowed so a throttled/down fallback
/// degrades to a clean "not found" instead of surfacing a server error.
/// Non-best-effort errors (the primary provider, e.g. Open Food Facts) are
/// surfaced when every provider fails.
///
/// Text searches merge the non-empty `Success` lists from all providers,
/// de-duplicated by barcode (first occurrence wins); best-effort failures are
/// skipped the same way.
class ChainedProductDataProvider implements ProductDataProvider {
  ChainedProductDataProvider(
    this._providers, {
    this.bestEffort = const {},
  });

  final List<ProductDataProvider> _providers;

  /// Providers whose hard failures are tolerated (results only, never errors).
  final Set<ProductDataProvider> bestEffort;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    AppFailure? firstPrimaryError;
    for (final provider in _providers) {
      // Skip unhealthy providers proactively.
      if (!await provider.isHealthy()) {
        continue;
      }
      final result = await provider.lookupBarcode(barcode);
      if (result is Success<Product>) {
        return result;
      }
      if (result is Failure<Product>) {
        if (result.error is NotFoundFailure) {
          continue;
        }
        // Best-effort providers contribute results, never errors.
        if (!bestEffort.contains(provider)) {
          firstPrimaryError ??= result.error;
        }
      }
    }
    return firstPrimaryError == null
        ? Failure(NotFoundFailure('Product $barcode not found in any source'))
        : Failure(firstPrimaryError);
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    final byBarcode = <String, Product>{};
    AppFailure? firstPrimaryError;
    for (final provider in _providers) {
      // Skip unhealthy providers proactively.
      if (!await provider.isHealthy()) {
        continue;
      }
      final result = await provider.searchProduct(query);
      if (result is Success<List<Product>>) {
        for (final product in result.value) {
          byBarcode.putIfAbsent(product.barcode, () => product);
        }
      } else if (result is Failure<List<Product>>) {
        if (result.error is NotFoundFailure) {
          continue;
        }
        if (!bestEffort.contains(provider)) {
          firstPrimaryError ??= result.error;
        }
      }
    }
    if (byBarcode.isNotEmpty) {
      return Success(byBarcode.values.toList());
    }
    return firstPrimaryError == null
        ? const Success(<Product>[])
        : Failure(firstPrimaryError);
  }

  @override
  Future<bool> isHealthy() async {
    // Chain is healthy if at least one provider is healthy.
    for (final provider in _providers) {
      if (await provider.isHealthy()) return true;
    }
    return false;
  }
}
