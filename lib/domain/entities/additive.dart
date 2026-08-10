import '../../shared/enums/additive_risk.dart';

/// Immutable domain entity for a food additive (E-code / INS number).
class Additive {
  const Additive({
    required this.code,
    required this.name,
    required this.risk,
    this.descriptionEn,
    this.descriptionHi,
    this.isAllergen = false,
  });

  /// E-number or INS code, e.g. 'E330'.
  final String code;

  /// Common name, e.g. 'Citric acid'.
  final String name;

  /// Risk classification for Indian users.
  final AdditiveRisk risk;

  /// Simple-language explanation (English).
  final String? descriptionEn;

  /// Simple-language explanation (Hindi).
  final String? descriptionHi;

  /// Whether this additive is a known allergen trigger.
  final bool isAllergen;
}