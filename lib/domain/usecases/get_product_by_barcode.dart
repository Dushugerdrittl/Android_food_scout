import '../../core/utils/result.dart';
import '../entities/product.dart';
import '../repositories/product_repository.dart';

/// Looks up a product by barcode using the repository abstraction.
class GetProductByBarcode {
  const GetProductByBarcode(this._repository);

  final ProductRepository _repository;

  Future<Result<Product>> call(String barcode) => _repository.getProduct(barcode);
}