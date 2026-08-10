import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import '../../../models/product.dart';
import '../../../services/firebase/firestore/firestore_service.dart';
import 'product_repository.dart';

/// Firestore-backed [ProductRepository] for the `products/{barcode}` catalog.
///
/// Stores products keyed by canonical EAN-13 barcode. Reads return
/// `Success(null)` when no document exists (a cache miss, not an error) so the
/// lookup service can distinguish "not found" from an actual Firestore failure.
class FirestoreProductRepository implements ProductRepository {
  FirestoreProductRepository(this._collection);

  final FirestoreCollection<Product> _collection;

  @override
  Future<Result<Product?>> getProduct(String barcode) async {
    if (barcode.isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    return _collection.get(barcode);
  }

  @override
  Future<Result<void>> saveProduct(Product product) async {
    if (product.barcode.isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    return _collection.set(product.barcode, product);
  }

  @override
  Future<Result<void>> deleteProduct(String barcode) async {
    if (barcode.isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    return _collection.delete(barcode);
  }

  @override
  Future<Result<bool>> productExists(String barcode) async {
    if (barcode.isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    final result = await _collection.get(barcode);
    return switch (result) {
      Success(:final value) => Success(value != null),
      Failure(:final error) => Failure(error),
    };
  }
}