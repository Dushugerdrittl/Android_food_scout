import '../../core/utils/result.dart';
import '../../models/product.dart';

/// Contract for sourcing product data from an external provider.
///
/// Lives in `domain/repositories/` so presentation depends on an interface,
/// not a vendor SDK. Implementations map provider payloads (e.g. Open Food
/// Facts JSON) to the shared [Product] model behind this contract — swapping
/// one product database for another is a single-file change.
///
/// Failures surface as [AppFailure] subtypes wrapped in a [Result]:
/// - [NotFoundFailure] — barcode unregistered / search yielded no results
/// - [NetworkFailure]  — offline, timeouts, DNS
/// - [ServerFailure]   — downstream 5xx
/// - [ParseFailure]    — payload could not be mapped to [Product]
///
/// No implementations exist yet; integrate per provider when added.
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
}