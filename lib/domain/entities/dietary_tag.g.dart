// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dietary_tag.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DietaryTagImpl _$$DietaryTagImplFromJson(Map<String, dynamic> json) =>
    _$DietaryTagImpl(
      novaGroup:
          $enumDecodeNullable(_$NovaGroupEnumMap, json['novaGroup']) ??
          NovaGroup.unknown,
      dietaryFlags:
          (json['dietaryFlags'] as List<dynamic>?)
              ?.map((e) => $enumDecode(_$DietaryPreferenceEnumMap, e))
              .toSet() ??
          const <DietaryPreference>{},
      allergens:
          (json['allergens'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      highRiskAdditives:
          (json['highRiskAdditives'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$$DietaryTagImplToJson(_$DietaryTagImpl instance) =>
    <String, dynamic>{
      'novaGroup': _$NovaGroupEnumMap[instance.novaGroup]!,
      'dietaryFlags': instance.dietaryFlags
          .map((e) => _$DietaryPreferenceEnumMap[e]!)
          .toList(),
      'allergens': instance.allergens,
      'highRiskAdditives': instance.highRiskAdditives,
    };

const _$NovaGroupEnumMap = {
  NovaGroup.minimallyProcessed: 'minimallyProcessed',
  NovaGroup.culinaryIngredients: 'culinaryIngredients',
  NovaGroup.processed: 'processed',
  NovaGroup.ultraProcessed: 'ultraProcessed',
  NovaGroup.unknown: 'unknown',
};

const _$DietaryPreferenceEnumMap = {
  DietaryPreference.vegan: 'vegan',
  DietaryPreference.vegetarian: 'vegetarian',
  DietaryPreference.glutenFree: 'glutenFree',
  DietaryPreference.palmOilFree: 'palmOilFree',
  DietaryPreference.nutFree: 'nutFree',
  DietaryPreference.dairyFree: 'dairyFree',
  DietaryPreference.soyFree: 'soyFree',
  DietaryPreference.noAddedSugar: 'noAddedSugar',
  DietaryPreference.lowSodium: 'lowSodium',
  DietaryPreference.alcoholFree: 'alcoholFree',
  DietaryPreference.shellfishFree: 'shellfishFree',
  DietaryPreference.kosher: 'kosher',
  DietaryPreference.halal: 'halal',
};
