import '../../shared/enums/processing_level.dart';
import 'additive.dart';

/// Aggregate root domain entity representing a scanned packaged food product.
class Product {
  const Product({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.price,
    required this.ingredients,
    required this.additives,
    required this.processingLevel,
    required this.nutritionalScore,
  });

  /// EAN-13 barcode (canonical).
  final String barcode;

  /// Product name (e.g. "Maggi 2 Minute Noodles Masala").
  final String name;

  /// Brand (e.g. "Nestlé Maggi").
  final String brand;

  /// Packaging image URL (Cloud Storage).
  final String? imageUrl;

  /// Market price in INR.
  final double? price;

  /// Raw ingredient list from the label.
  final List<String> ingredients;

  /// Parsed additives extracted from ingredients.
  final List<Additive> additives;

  /// NOVA-style processing category.
  final ProcessingLevel processingLevel;

  /// Aggregate health score (—100 to +100). Higher = better.
  final int nutritionalScore;
}