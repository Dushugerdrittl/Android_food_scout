import 'package:freezed_annotation/freezed_annotation.dart';

import 'ingredient.dart';
import 'nutrition.dart';
import '../shared/enums/ingredient_source.dart';
import '../shared/enums/product_identification_status.dart';
import '../shared/enums/verification_status.dart';

part 'product.freezed.dart';
part 'product.g.dart';

/// Immutable, JSON-serializable product model (shared cross-feature DTO).
///
/// Generated with Freezed + json_serializable (ADR-05):
/// - value equality via `==`/`hashCode`
/// - `copyWith` for non-destructive updates
/// - version-tolerant `fromJson`/`toJson`
///
/// `explicitToJson: true` makes nested value objects (e.g. [Nutrition], [Ingredient])
/// serialize through their own `toJson()` — a clean JSON contract for maps.
/// JSON keys match the property names exactly (e.g. `imageUrl`, `createdAt`);
/// DateTime fields serialize as ISO-8601 strings by default.
///
/// Lives in `lib/models/` per the blueprint (cross-feature shared models).
/// No repository/use-case logic lives here; persistence mapping happens in
/// the data/repository layers.
@freezed
abstract class Product with _$Product {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory Product({
    /// EAN-13 (or GTIN) barcode — canonical product key.
    required String barcode,

    /// Product name, e.g. 'Maggi 2 Minute Noodles Masala'.
    required String name,

    /// Product identification status in the database/lookup.
    @Default(ProductIdentificationStatus.unknown) ProductIdentificationStatus identificationStatus,

    /// Brand, e.g. 'Nestlé Maggi'.
    String? brand,

    /// Packaging/label image URL.
    String? imageUrl,

    /// Nutrition facts as reported on the label.
    Nutrition? nutrition,

    /// Structured ingredient list with metadata (source, confidence, status).
    List<Ingredient>? ingredients,

    /// Product categories (e.g. ['Instant Noodles', 'Snacks']).
    List<String>? categories,

    /// Country of origin/manufacture, ISO 3166-1 alpha-2 (e.g. 'IN').
    String? country,

    /// When the product record was first created (UTC).
    DateTime? createdAt,

    /// When the product record was last updated (UTC).
    DateTime? updatedAt,

    /// Primary source of ingredient data for this product.
    @Default(IngredientSource.unknown) IngredientSource ingredientSource,

    /// Overall confidence level (0.0-1.0) for this product's ingredient data.
    double? confidence,

    /// Verification status of this product's ingredient data.
    @Default(VerificationStatus.unknown) VerificationStatus verificationStatus,

    /// When this product's ingredient data was last updated (UTC).
    DateTime? ingredientLastUpdated,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);
}