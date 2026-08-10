import '../../../../models/cached_product.dart';
import '../../../../models/product.dart';
import '../firestore_converter.dart';

/// [FirestoreConverter] for [CachedProduct] — the product-lookup cache.
///
/// Stored as `product_cache/{barcode}` documents keyed by EAN-13:
/// ```json
/// {
///   "barcode": "8901058000818",
///   "cachedAt": "2026-08-06T00:00:00.000Z",
///   "product": {Product.toJson map}   // nested OFF-resolved snapshot
/// }
/// ```
/// `cachedAt` is stored as an ISO-8601 string via [DateTime.toIso8601String]
/// so this converter stays pure Dart. The nested [Product] snapshot uses its
/// own Freezed `toJson`/`fromJson` (version-tolerant, ADR-05).
class ProductCacheConverter implements FirestoreConverter<CachedProduct> {
  const ProductCacheConverter();

  static const ProductCacheConverter instance = ProductCacheConverter();

  @override
  CachedProduct fromMap(Map<String, dynamic> map, {String? documentId}) {
    final productMap = map['product'];
    if (productMap is! Map) {
      throw const FormatException('Missing "product" map in cache entry');
    }
    return CachedProduct(
      product: Product.fromJson(Map<String, dynamic>.from(productMap)),
      cachedAt:
          DateTime.tryParse(map['cachedAt'] as String? ?? '')?.toUtc() ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  @override
  Map<String, dynamic> toMap(CachedProduct model) {
    return {
      'barcode': model.product.barcode,
      'cachedAt': model.cachedAt.toIso8601String(),
      'product': model.product.toJson(),
    };
  }
}