// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ingredient.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$IngredientImpl _$$IngredientImplFromJson(Map<String, dynamic> json) =>
    _$IngredientImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      aliases: (json['aliases'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      description: json['description'] as String?,
      healthEffects: (json['healthEffects'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      riskLevel: json['riskLevel'] as String?,
      isAllergen: json['isAllergen'] as bool? ?? false,
      references: (json['references'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      status:
          $enumDecodeNullable(_$IngredientStatusEnumMap, json['status']) ??
          IngredientStatus.unknown,
      source:
          $enumDecodeNullable(_$IngredientSourceEnumMap, json['source']) ??
          IngredientSource.unknown,
      confidence: (json['confidence'] as num?)?.toDouble(),
      lastUpdated: json['lastUpdated'] == null
          ? null
          : DateTime.parse(json['lastUpdated'] as String),
      verificationStatus:
          $enumDecodeNullable(
            _$VerificationStatusEnumMap,
            json['verificationStatus'],
          ) ??
          VerificationStatus.unknown,
    );

Map<String, dynamic> _$$IngredientImplToJson(_$IngredientImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'aliases': instance.aliases,
      'description': instance.description,
      'healthEffects': instance.healthEffects,
      'riskLevel': instance.riskLevel,
      'isAllergen': instance.isAllergen,
      'references': instance.references,
      'status': _$IngredientStatusEnumMap[instance.status]!,
      'source': _$IngredientSourceEnumMap[instance.source]!,
      'confidence': instance.confidence,
      'lastUpdated': instance.lastUpdated?.toIso8601String(),
      'verificationStatus':
          _$VerificationStatusEnumMap[instance.verificationStatus]!,
    };

const _$IngredientStatusEnumMap = {
  IngredientStatus.available: 'available',
  IngredientStatus.missing: 'missing',
  IngredientStatus.incomplete: 'incomplete',
  IngredientStatus.unknown: 'unknown',
};

const _$IngredientSourceEnumMap = {
  IngredientSource.openFoodFacts: 'openFoodFacts',
  IngredientSource.externalApi: 'externalApi',
  IngredientSource.ocr: 'ocr',
  IngredientSource.userSubmitted: 'userSubmitted',
  IngredientSource.scoutVerified: 'scoutVerified',
  IngredientSource.unknown: 'unknown',
};

const _$VerificationStatusEnumMap = {
  VerificationStatus.verified: 'verified',
  VerificationStatus.pending: 'pending',
  VerificationStatus.rejected: 'rejected',
  VerificationStatus.unknown: 'unknown',
};
