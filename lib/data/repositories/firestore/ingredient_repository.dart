import '../../../core/utils/result.dart';
import '../../../models/ingredient.dart';

/// Firestore repository contract for the `ingredients/{id}` collection.
///
/// Data-layer contract operating on the shared Freezed [Ingredient] model.
/// No implementation here — Firestore implementations are wired via Riverpod
/// providers.
abstract interface class IngredientRepository {
  /// Reads an ingredient by id (E-number/INS, e.g. 'E330').
  ///
  /// Returns `Success(null)` when no document exists.
  Future<Result<Ingredient?>> getIngredient(String id);

  /// Creates or overwrites the `ingredients/{id}` document.
  Future<Result<void>> saveIngredient(Ingredient ingredient);

  /// Deletes the ingredient document. No-op when absent.
  Future<Result<void>> deleteIngredient(String id);

  /// Whether an ingredient document exists.
  Future<Result<bool>> ingredientExists(String id);
}