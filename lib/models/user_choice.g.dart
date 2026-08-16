// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_choice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserChoiceImpl _$$UserChoiceImplFromJson(Map<String, dynamic> json) =>
    _$UserChoiceImpl(
      id: json['id'] as String,
      productName: json['productName'] as String,
      score: (json['score'] as num).toInt(),
      riskLevel: json['riskLevel'] as String,
      scannedAt: DateTime.parse(json['scannedAt'] as String),
      notes: json['notes'] as String?,
    );

Map<String, dynamic> _$$UserChoiceImplToJson(_$UserChoiceImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'productName': instance.productName,
      'score': instance.score,
      'riskLevel': instance.riskLevel,
      'scannedAt': instance.scannedAt.toIso8601String(),
      'notes': instance.notes,
    };
