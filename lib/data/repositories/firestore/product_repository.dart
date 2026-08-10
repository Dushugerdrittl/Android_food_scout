import '../../../core/utils/result.dart';
import '../../../models/product.dart';

/// Firestore repository contract for the `products/{barcode}` collection.
///
/// Data-layer contract (distinct from the domain `ProductRepository` in
/// `lib/domain/repositories/`, which targets the local cache). Operates on
/// the shared Freezed [Product] model. No implementation here — Firestore
/// implementations are wired via Riverpod providers.
abstract interface class ProductRepository {
  /// Reads a product by canonical EAN-13 barcode.
  ///
  /// Returns `Success(null)` when no document exists.
  Future<Result<Product?>> getProduct(String barcode);

  /// Creates or overwrites the `products/{barcode}` document.
  Future<Result<void>> saveProduct(Product product);

  /// Deletes the product document. No-op when absent.
  Future<Result<void>> deleteProduct(String barcode);

  /// Whether a product document exists.
  Future<Result<bool>> productExists(String barcode);
}