// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cached_product.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CachedProductImpl _$$CachedProductImplFromJson(Map<String, dynamic> json) =>
    _$CachedProductImpl(
      product: Product.fromJson(json['product'] as Map<String, dynamic>),
      cachedAt: DateTime.parse(json['cachedAt'] as String),
      dietaryTag: json['dietaryTag'] == null
          ? null
          : DietaryTag.fromJson(json['dietaryTag'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$CachedProductImplToJson(_$CachedProductImpl instance) =>
    <String, dynamic>{
      'product': instance.product.toJson(),
      'cachedAt': instance.cachedAt.toIso8601String(),
      'dietaryTag': instance.dietaryTag?.toJson(),
    };
