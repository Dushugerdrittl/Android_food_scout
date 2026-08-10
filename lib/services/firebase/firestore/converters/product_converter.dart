import '../../../../models/product.dart';
import '../firestore_converter.dart';

/// [FirestoreConverter] for [Product] — the shared Freezed product DTO.
///
/// Products are stored as `products/{barcode}` documents keyed by the
/// canonical EAN-13 barcode:
/// ```json
/// {
///   "barcode": "8901058000818",
///   "name": "Maggi 2 Minute Noodles Masala",
///   "brand": "Nestlé Maggi",
///   "imageUrl": "https://example.com/front.png",
///   "nutrition": {Nutrition.toJson map},
///   "ingredients": ["Wheat flour", "Palm oil", ...],
///   "categories": ["Instant Noodles"],
///   "country": "IN",
///   "createdAt": "2026-08-06T00:00:00.000Z",
///   "updatedAt": "2026-08-06T00:00:00.000Z"
/// }
/// ```
/// Serializes through the model's Freezed `toJson`/`fromJson`
/// (version-tolerant, ADR-05) — the same pattern the product-lookup cache
/// converter (`product_cache_converter.dart`) uses for nested snapshots.
/// DateTime fields become ISO-8601 strings, so this converter stays pure Dart
/// (never `Timestamp`); `fromJson` normalizes them back to `DateTime`.
class ProductConverter implements FirestoreConverter<Product> {
  const ProductConverter();

  static const ProductConverter instance = ProductConverter();

  @override
  Product fromMap(Map<String, dynamic> map, {String? documentId}) {
    return Product.fromJson(map);
  }

  @override
  Map<String, dynamic> toMap(Product model) {
    return model.toJson();
  }
}