import '../../core/utils/result.dart';
import '../entities/product.dart';

/// Contract for product lookups. Implementations (remote REST, cache, Open
/// Food Facts) are swapped via Riverpod without touching domain/UI code.
abstract interface class ProductRepository {
  /// Looks up a product by canonical EAN-13 barcode.
  Future<Result<Product>> getProduct(String barcode);

  /// Persist a product in the local cache (Hive) for offline access.
  Future<Result<void>> cacheProduct(Product product);

  /// Returns all products cached locally.
  Future<Result<List<Product>>> getCachedProducts();
}
