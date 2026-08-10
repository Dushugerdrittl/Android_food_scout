/// Centralised REST endpoint names.
///
/// Keeping endpoint names here prevents string drift in feature code
/// as the schema evolves.
abstract final class ApiEndpoints {
  // ── Open Food Facts enrichment (optional, v2) ───────
  static const String openFoodFactsBase =
      'https://world.openfoodfacts.org/api/v2';
  static const String openFoodFactsProduct = '$openFoodFactsBase/product/';
}