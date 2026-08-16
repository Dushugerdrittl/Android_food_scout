/// Ingredient availability status.
enum IngredientStatus {
  /// Ingredient is available/found in the product.
  available,

  /// Ingredient is missing from the product.
  missing,

  /// Ingredient data is incomplete.
  incomplete,

  /// Unknown ingredient availability status.
  unknown,
}