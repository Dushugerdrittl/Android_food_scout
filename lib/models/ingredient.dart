import 'package:freezed_annotation/freezed_annotation.dart';

import '../shared/enums/ingredient_source.dart';
import '../shared/enums/ingredient_status.dart';
import '../shared/enums/verification_status.dart';

part 'ingredient.freezed.dart';
part 'ingredient.g.dart';

/// Immutable, JSON-serializable ingredient model (shared cross-feature DTO).
///
/// Generated with Freezed + json_serializable (ADR-05):
/// - value equality via `==`/`hashCode`
/// - `copyWith` for non-destructive updates
/// - version-tolerant `fromJson`/`toJson`
///
/// `explicitToJson: true` keeps a clean JSON contract for nested values.
/// JSON keys match the property names exactly; no business logic lives here.
@freezed
abstract class Ingredient with _$Ingredient {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory Ingredient({
    /// Canonical ingredient identifier (E-number/INS where applicable).
    required String id,

    /// Common name, e.g. 'Citric acid'.
    required String name,

    /// Alternative names/synonyms.
    List<String>? aliases,

    /// Simple-language explanation.
    String? description,

    /// Known health effects.
    List<String>? healthEffects,

    /// Risk classification label.
    String? riskLevel,

    /// Whether this ingredient is a known allergen trigger.
    @Default(false) bool isAllergen,

    /// Source references (URLs, standards, citations).
    List<String>? references,

    /// Availability status of this ingredient in the product.
    @Default(IngredientStatus.unknown) IngredientStatus status,

    /// Source of this ingredient data.
    @Default(IngredientSource.unknown) IngredientSource source,

    /// Confidence level (0.0-1.0) for this ingredient's accuracy.
    double? confidence,

    /// When this ingredient data was last updated (UTC).
    DateTime? lastUpdated,

    /// Verification status of this ingredient data.
    @Default(VerificationStatus.unknown) VerificationStatus verificationStatus,
  }) = _Ingredient;

  factory Ingredient.fromJson(Map<String, dynamic> json) =>
      _$IngredientFromJson(json);
}