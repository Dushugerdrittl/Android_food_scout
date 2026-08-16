// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ProductImpl _$$ProductImplFromJson(Map<String, dynamic> json) =>
    _$ProductImpl(
      barcode: json['barcode'] as String,
      name: json['name'] as String,
      identificationStatus:
          $enumDecodeNullable(
            _$ProductIdentificationStatusEnumMap,
            json['identificationStatus'],
          ) ??
          ProductIdentificationStatus.unknown,
      brand: json['brand'] as String?,
      imageUrl: json['imageUrl'] as String?,
      nutrition: json['nutrition'] == null
          ? null
          : Nutrition.fromJson(json['nutrition'] as Map<String, dynamic>),
      ingredients: (json['ingredients'] as List<dynamic>?)
          ?.map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
          .toList(),
      categories: (json['categories'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      country: json['country'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
      ingredientSource:
          $enumDecodeNullable(
            _$IngredientSourceEnumMap,
            json['ingredientSource'],
          ) ??
          IngredientSource.unknown,
      confidence: (json['confidence'] as num?)?.toDouble(),
      verificationStatus:
          $enumDecodeNullable(
            _$VerificationStatusEnumMap,
            json['verificationStatus'],
          ) ??
          VerificationStatus.unknown,
      ingredientLastUpdated: json['ingredientLastUpdated'] == null
          ? null
          : DateTime.parse(json['ingredientLastUpdated'] as String),
    );

Map<String, dynamic> _$$ProductImplToJson(
  _$ProductImpl instance,
) => <String, dynamic>{
  'barcode': instance.barcode,
  'name': instance.name,
  'identificationStatus':
      _$ProductIdentificationStatusEnumMap[instance.identificationStatus]!,
  'brand': instance.brand,
  'imageUrl': instance.imageUrl,
  'nutrition': instance.nutrition?.toJson(),
  'ingredients': instance.ingredients?.map((e) => e.toJson()).toList(),
  'categories': instance.categories,
  'country': instance.country,
  'createdAt': instance.createdAt?.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
  'ingredientSource': _$IngredientSourceEnumMap[instance.ingredientSource]!,
  'confidence': instance.confidence,
  'verificationStatus':
      _$VerificationStatusEnumMap[instance.verificationStatus]!,
  'ingredientLastUpdated': instance.ingredientLastUpdated?.toIso8601String(),
};

const _$ProductIdentificationStatusEnumMap = {
  ProductIdentificationStatus.found: 'found',
  ProductIdentificationStatus.notFound: 'notFound',
  ProductIdentificationStatus.unknown: 'unknown',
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
