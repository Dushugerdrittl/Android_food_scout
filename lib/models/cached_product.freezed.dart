// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cached_product.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CachedProduct _$CachedProductFromJson(Map<String, dynamic> json) {
  return _CachedProduct.fromJson(json);
}

/// @nodoc
mixin _$CachedProduct {
  /// The cached product snapshot.
  Product get product => throw _privateConstructorUsedError;

  /// UTC timestamp when the lookup was cached (cache-entry metadata).
  DateTime get cachedAt => throw _privateConstructorUsedError;

  /// Pre-computed dietary assessment (Nova group, allergens, flags).
  /// Null when dietary analysis has not been performed yet.
  DietaryTag? get dietaryTag => throw _privateConstructorUsedError;

  /// Serializes this CachedProduct to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CachedProductCopyWith<CachedProduct> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CachedProductCopyWith<$Res> {
  factory $CachedProductCopyWith(
    CachedProduct value,
    $Res Function(CachedProduct) then,
  ) = _$CachedProductCopyWithImpl<$Res, CachedProduct>;
  @useResult
  $Res call({Product product, DateTime cachedAt, DietaryTag? dietaryTag});

  $ProductCopyWith<$Res> get product;
  $DietaryTagCopyWith<$Res>? get dietaryTag;
}

/// @nodoc
class _$CachedProductCopyWithImpl<$Res, $Val extends CachedProduct>
    implements $CachedProductCopyWith<$Res> {
  _$CachedProductCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? product = null,
    Object? cachedAt = null,
    Object? dietaryTag = freezed,
  }) {
    return _then(
      _value.copyWith(
            product: null == product
                ? _value.product
                : product // ignore: cast_nullable_to_non_nullable
                      as Product,
            cachedAt: null == cachedAt
                ? _value.cachedAt
                : cachedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            dietaryTag: freezed == dietaryTag
                ? _value.dietaryTag
                : dietaryTag // ignore: cast_nullable_to_non_nullable
                      as DietaryTag?,
          )
          as $Val,
    );
  }

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProductCopyWith<$Res> get product {
    return $ProductCopyWith<$Res>(_value.product, (value) {
      return _then(_value.copyWith(product: value) as $Val);
    });
  }

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DietaryTagCopyWith<$Res>? get dietaryTag {
    if (_value.dietaryTag == null) {
      return null;
    }

    return $DietaryTagCopyWith<$Res>(_value.dietaryTag!, (value) {
      return _then(_value.copyWith(dietaryTag: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$CachedProductImplCopyWith<$Res>
    implements $CachedProductCopyWith<$Res> {
  factory _$$CachedProductImplCopyWith(
    _$CachedProductImpl value,
    $Res Function(_$CachedProductImpl) then,
  ) = __$$CachedProductImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({Product product, DateTime cachedAt, DietaryTag? dietaryTag});

  @override
  $ProductCopyWith<$Res> get product;
  @override
  $DietaryTagCopyWith<$Res>? get dietaryTag;
}

/// @nodoc
class __$$CachedProductImplCopyWithImpl<$Res>
    extends _$CachedProductCopyWithImpl<$Res, _$CachedProductImpl>
    implements _$$CachedProductImplCopyWith<$Res> {
  __$$CachedProductImplCopyWithImpl(
    _$CachedProductImpl _value,
    $Res Function(_$CachedProductImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? product = null,
    Object? cachedAt = null,
    Object? dietaryTag = freezed,
  }) {
    return _then(
      _$CachedProductImpl(
        product: null == product
            ? _value.product
            : product // ignore: cast_nullable_to_non_nullable
                  as Product,
        cachedAt: null == cachedAt
            ? _value.cachedAt
            : cachedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        dietaryTag: freezed == dietaryTag
            ? _value.dietaryTag
            : dietaryTag // ignore: cast_nullable_to_non_nullable
                  as DietaryTag?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$CachedProductImpl implements _CachedProduct {
  const _$CachedProductImpl({
    required this.product,
    required this.cachedAt,
    this.dietaryTag,
  });

  factory _$CachedProductImpl.fromJson(Map<String, dynamic> json) =>
      _$$CachedProductImplFromJson(json);

  /// The cached product snapshot.
  @override
  final Product product;

  /// UTC timestamp when the lookup was cached (cache-entry metadata).
  @override
  final DateTime cachedAt;

  /// Pre-computed dietary assessment (Nova group, allergens, flags).
  /// Null when dietary analysis has not been performed yet.
  @override
  final DietaryTag? dietaryTag;

  @override
  String toString() {
    return 'CachedProduct(product: $product, cachedAt: $cachedAt, dietaryTag: $dietaryTag)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CachedProductImpl &&
            (identical(other.product, product) || other.product == product) &&
            (identical(other.cachedAt, cachedAt) ||
                other.cachedAt == cachedAt) &&
            (identical(other.dietaryTag, dietaryTag) ||
                other.dietaryTag == dietaryTag));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, product, cachedAt, dietaryTag);

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CachedProductImplCopyWith<_$CachedProductImpl> get copyWith =>
      __$$CachedProductImplCopyWithImpl<_$CachedProductImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CachedProductImplToJson(this);
  }
}

abstract class _CachedProduct implements CachedProduct {
  const factory _CachedProduct({
    required final Product product,
    required final DateTime cachedAt,
    final DietaryTag? dietaryTag,
  }) = _$CachedProductImpl;

  factory _CachedProduct.fromJson(Map<String, dynamic> json) =
      _$CachedProductImpl.fromJson;

  /// The cached product snapshot.
  @override
  Product get product;

  /// UTC timestamp when the lookup was cached (cache-entry metadata).
  @override
  DateTime get cachedAt;

  /// Pre-computed dietary assessment (Nova group, allergens, flags).
  /// Null when dietary analysis has not been performed yet.
  @override
  DietaryTag? get dietaryTag;

  /// Create a copy of CachedProduct
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CachedProductImplCopyWith<_$CachedProductImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
