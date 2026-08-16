import '../../core/utils/result.dart';
import '../../models/product.dart';

/// Contract for sourcing product data from an external provider.
///
/// Lives in `domain/repositories/` so presentation depends on an interface,
/// not a vendor SDK. Implementations map provider payloads to the shared
/// [Product] model behind this contract — swapping or adding a product
/// database is a single-file change.
///
/// Current implementations (see `services/`):
/// - `OpenFoodFactsProvider` — primary; keyless, richest (nutrition,
///   ingredients), largest open food database
/// - `SpoonacularProvider` — optional fallback (free key); OFF-derived catalog
/// - `UpcItemDbProvider` — keyless last resort; name/brand/image only
/// - `ChainedProductDataProvider` — composes the above into a fallback chain
///
/// Failures surface as [AppFailure] subtypes wrapped in a [Result]:
/// - [NotFoundFailure] — barcode unregistered / search yielded no results
/// - [NetworkFailure]  — offline, timeouts, DNS
/// - [ServerFailure]   — downstream 5xx
/// - [ParseFailure]    — payload could not be mapped to [Product]
abstract interface class ProductDataProvider {
  /// Looks up a single product by its EAN-13 (or GTIN) barcode.
  ///
  /// Returns [Success] with the product when the barcode is registered,
  /// [NotFoundFailure] when the provider has no record for it, or another
  /// [AppFailure] subtype (network, server, parse) as described above.
  Future<Result<Product>> lookupBarcode(String barcode);

  /// Searches products by name, brand, or category keyword.
  ///
  /// Returns [Success] with zero or more matches, or an [AppFailure] subtype
  /// (typically [NetworkFailure], [ServerFailure], or [ParseFailure]).
  Future<Result<List<Product>>> searchProduct(String query);

  /// Returns whether this provider is currently healthy and should be tried.
  ///
  /// Implementations can track consecutive failures, circuit-breaker state,
  /// or API quota to return `false` proactively. The [ChainedProductDataProvider]
  /// will skip providers that report unhealthy, avoiding wasted requests.
  ///
  /// Default implementation returns `true` (always healthy).
  Future<bool> isHealthy() async => true;
}