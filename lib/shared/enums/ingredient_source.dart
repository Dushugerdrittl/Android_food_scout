/// Source of ingredient data.
enum IngredientSource {
  /// Open Food Facts database.
  openFoodFacts,

  /// External API (Spoonacular, UPCItemDB, etc.).
  externalApi,

  /// OCR from product label image.
  ocr,

  /// User-submitted data.
  userSubmitted,

  /// Verified by Scout team.
  scoutVerified,

  /// Unknown source.
  unknown,
}