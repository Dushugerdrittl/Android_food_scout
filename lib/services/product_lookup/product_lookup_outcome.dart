import '../../core/errors/failure.dart';
import '../../models/product.dart';

/// Discriminated outcome of a barcode lookup that lets presentation render a
/// "Product not found" card (with community-contribution / manual-entry CTA)
/// without polluting the recent-scans feed with a generic "Unknown product"
/// row.
///
/// Returned by [ProductLookupService.lookupDetailed] when callers need more
/// than the bare `Result<Product>` contract.
sealed class ProductLookupOutcome {
  const ProductLookupOutcome();
}

/// The barcode resolved to a real [Product].
///
/// [fromCache] is `true` when the value came from the on-device cache (fresh
/// or stale under stale-while-revalidate); [isStale] flags a cached value that
/// is being (or has been) revalidated in the background.
class ProductFound extends ProductLookupOutcome {
  const ProductFound(
    this.product, {
    this.fromCache = false,
    this.isStale = false,
  });

  final Product product;
  final bool fromCache;
  final bool isStale;
}

/// The barcode is valid but unknown to every source.
///
/// Carries the cleaned [barcode] so the UI can offer manual re-entry and a
/// community-contribution CTA. This deliberately is NOT a `Failure` — an
/// unknown barcode is an expected, non-error outcome and must not be recorded
/// as a normal scan.
class ProductNotFound extends ProductLookupOutcome {
  const ProductNotFound(this.barcode);

  final String barcode;
}

/// The lookup could not be completed (offline, server error, parse failure).
class ProductLookupError extends ProductLookupOutcome {
  const ProductLookupError(this.error);

  final AppFailure error;
}
