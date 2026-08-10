import 'package:freezed_annotation/freezed_annotation.dart';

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
  }) = _Ingredient;

  factory Ingredient.fromJson(Map<String, dynamic> json) =>
      _$IngredientFromJson(json);
}