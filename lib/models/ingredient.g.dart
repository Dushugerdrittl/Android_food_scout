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
    };
