import '../../core/utils/result.dart';
import '../entities/additive.dart';

/// Contract for additive lookups (E-code / INS database).
abstract interface class AdditiveRepository {
  /// Resolves an additive by E-code (e.g. 'E330') or INS number.
  Future<Result<Additive?>> getAdditive(String code);

  /// Bulk resolves additives found in an ingredient list.
  Future<Result<List<Additive>>> resolveIngredients(List<String> ingredients);
}