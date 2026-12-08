import 'package:freezed_annotation/freezed_annotation.dart';

part 'nutrition.freezed.dart';
part 'nutrition.g.dart';

/// Immutable, JSON-serializable nutrition-facts model (shared cross-feature DTO).
///
/// Generated with Freezed + json_serializable (ADR-05):
/// - value equality via `==`/`hashCode`
/// - `copyWith` for non-destructive updates
/// - version-tolerant `fromJson`/`toJson`
///
/// `explicitToJson: true` keeps a clean JSON contract for nested values.
/// Values are normalized per 100 g by the product-data provider.
/// [servingSize] is the package's suggested portion, when available, and does
/// not change the basis of the stored nutrient values.
@freezed
abstract class Nutrition with _$Nutrition {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory Nutrition({
    /// Energy in kilocalories.
    double? calories,

    /// Protein in grams.
    double? protein,

    /// Total fat in grams.
    double? fat,

    /// Saturated fat in grams.
    double? saturatedFat,

    /// Total carbohydrates in grams.
    double? carbohydrates,

    /// Sugars in grams.
    double? sugar,

    /// Dietary fibre in grams.
    double? fiber,

    /// Sodium in milligrams.
    double? sodium,

    /// Label serving-size descriptor, e.g. '100 g', '1 packet (50 g)'.
    String? servingSize,
  }) = _Nutrition;

  factory Nutrition.fromJson(Map<String, dynamic> json) =>
      _$NutritionFromJson(json);
}
