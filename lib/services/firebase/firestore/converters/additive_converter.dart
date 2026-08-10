import '../../../../domain/entities/additive.dart';
import '../../../../shared/enums/additive_risk.dart';
import '../firestore_converter.dart';

/// [FirestoreConverter] for [Additive].
///
/// Additives are stored as a nested array inside a `products/{barcode}`
/// document:
/// ```json
/// { "additives": [{ "code": "E330", "name": "Citric acid", ... }] }
/// ```
class AdditiveConverter implements FirestoreConverter<Additive> {
  const AdditiveConverter();

  static const AdditiveConverter instance = AdditiveConverter();

  @override
  Additive fromMap(Map<String, dynamic> map, {String? documentId}) {
    final risk = AdditiveRisk.values.firstWhere(
      (r) => r.label == map['risk'],
      orElse: () => AdditiveRisk.unknown,
    );
    return Additive(
      code: map['code'] as String,
      name: map['name'] as String,
      risk: risk,
      descriptionEn: map['descriptionEn'] as String?,
      descriptionHi: map['descriptionHi'] as String?,
      isAllergen: map['isAllergen'] as bool? ?? false,
    );
  }

  @override
  Map<String, dynamic> toMap(Additive model) {
    return {
      'code': model.code,
      'name': model.name,
      'risk': model.risk.label,
      'descriptionEn': model.descriptionEn,
      'descriptionHi': model.descriptionHi,
      'isAllergen': model.isAllergen,
    };
  }
}