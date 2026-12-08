// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_choice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserChoiceImpl _$$UserChoiceImplFromJson(Map<String, dynamic> json) =>
    _$UserChoiceImpl(
      id: json['id'] as String,
      productName: json['productName'] as String,
      score: (json['score'] as num?)?.toInt(),
      riskLevel: json['riskLevel'] as String?,
      scannedAt: DateTime.parse(json['scannedAt'] as String),
      notes: json['notes'] as String?,
      consumedAt: json['consumedAt'] == null
          ? null
          : DateTime.parse(json['consumedAt'] as String),
      consumedGrams: (json['consumedGrams'] as num?)?.toDouble(),
      nutrition: json['nutrition'] == null
          ? null
          : Nutrition.fromJson(json['nutrition'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$UserChoiceImplToJson(_$UserChoiceImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'productName': instance.productName,
      'score': instance.score,
      'riskLevel': instance.riskLevel,
      'scannedAt': instance.scannedAt.toIso8601String(),
      'notes': instance.notes,
      'consumedAt': instance.consumedAt?.toIso8601String(),
      'consumedGrams': instance.consumedGrams,
      'nutrition': instance.nutrition?.toJson(),
    };
