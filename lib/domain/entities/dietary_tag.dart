import 'package:freezed_annotation/freezed_annotation.dart';

import '../../shared/enums/dietary_preference.dart';
import '../../shared/enums/nova_group.dart';

part 'dietary_tag.freezed.dart';
part 'dietary_tag.g.dart';

/// Domain entity representing dietary, allergen, and processing assessment
/// for a [Product].
///
/// This is computed from the product's ingredients and stored alongside
/// cached products for fast, offline-capable filtering. Freezed + json
/// (ADR-05) so it serializes within [CachedProduct].
@freezed
abstract class DietaryTag with _$DietaryTag {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory DietaryTag({
    /// NOVA processing classification (1-4).
    @Default(NovaGroup.unknown) NovaGroup novaGroup,

    /// Set of dietary preferences this product satisfies.
    @Default(<DietaryPreference>{}) Set<DietaryPreference> dietaryFlags,

    /// List of allergen names found in the ingredient list.
    @Default(<String>[]) List<String> allergens,

    /// List of high-risk additive codes (e.g. E102, E110) found in ingredients.
    @Default(<String>[]) List<String> highRiskAdditives,
  }) = _DietaryTag;

  factory DietaryTag.fromJson(Map<String, dynamic> json) =>
      _$DietaryTagFromJson(json);
}

/// Convenience helpers for [DietaryTag].
extension DietaryTagX on DietaryTag {
  /// Whether this product satisfies [preference].
  bool satisfies(DietaryPreference preference) =>
      dietaryFlags.contains(preference);
}
