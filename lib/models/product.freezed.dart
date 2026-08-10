// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Product _$ProductFromJson(Map<String, dynamic> json) {
  return _Product.fromJson(json);
}

/// @nodoc
mixin _$Product {
  /// EAN-13 (or GTIN) barcode — canonical product key.
  String get barcode => throw _privateConstructorUsedError;

  /// Product name, e.g. 'Maggi 2 Minute Noodles Masala'.
  String get name => throw _privateConstructorUsedError;

  /// Brand, e.g. 'Nestlé Maggi'.
  String? get brand => throw _privateConstructorUsedError;

  /// Packaging/label image URL.
  String? get imageUrl => throw _privateConstructorUsedError;

  /// Nutrition facts as reported on the label.
  Nutrition? get nutrition => throw _privateConstructorUsedError;

  /// Raw ingredient list from the label.
  List<String>? get ingredients => throw _privateConstructorUsedError;

  /// Product categories (e.g. ['Instant Noodles', 'Snacks']).
  List<String>? get categories => throw _privateConstructorUsedError;

  /// Country of origin/manufacture, ISO 3166-1 alpha-2 (e.g. 'IN').
  String? get country => throw _privateConstructorUsedError;

  /// When the product record was first created (UTC).
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// When the product record was last updated (UTC).
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this Product to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ProductCopyWith<Product> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ProductCopyWith<$Res> {
  factory $ProductCopyWith(Product value, $Res Function(Product) then) =
      _$ProductCopyWithImpl<$Res, Product>;
  @useResult
  $Res call({
    String barcode,
    String name,
    String? brand,
    String? imageUrl,
    Nutrition? nutrition,
    List<String>? ingredients,
    List<String>? categories,
    String? country,
    DateTime? createdAt,
    DateTime? updatedAt,
  });

  $NutritionCopyWith<$Res>? get nutrition;
}

/// @nodoc
class _$ProductCopyWithImpl<$Res, $Val extends Product>
    implements $ProductCopyWith<$Res> {
  _$ProductCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? barcode = null,
    Object? name = null,
    Object? brand = freezed,
    Object? imageUrl = freezed,
    Object? nutrition = freezed,
    Object? ingredients = freezed,
    Object? categories = freezed,
    Object? country = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            barcode: null == barcode
                ? _value.barcode
                : barcode // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            brand: freezed == brand
                ? _value.brand
                : brand // ignore: cast_nullable_to_non_nullable
                      as String?,
            imageUrl: freezed == imageUrl
                ? _value.imageUrl
                : imageUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            nutrition: freezed == nutrition
                ? _value.nutrition
                : nutrition // ignore: cast_nullable_to_non_nullable
                      as Nutrition?,
            ingredients: freezed == ingredients
                ? _value.ingredients
                : ingredients // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            categories: freezed == categories
                ? _value.categories
                : categories // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            country: freezed == country
                ? _value.country
                : country // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $NutritionCopyWith<$Res>? get nutrition {
    if (_value.nutrition == null) {
      return null;
    }

    return $NutritionCopyWith<$Res>(_value.nutrition!, (value) {
      return _then(_value.copyWith(nutrition: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ProductImplCopyWith<$Res> implements $ProductCopyWith<$Res> {
  factory _$$ProductImplCopyWith(
    _$ProductImpl value,
    $Res Function(_$ProductImpl) then,
  ) = __$$ProductImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String barcode,
    String name,
    String? brand,
    String? imageUrl,
    Nutrition? nutrition,
    List<String>? ingredients,
    List<String>? categories,
    String? country,
    DateTime? createdAt,
    DateTime? updatedAt,
  });

  @override
  $NutritionCopyWith<$Res>? get nutrition;
}

/// @nodoc
class __$$ProductImplCopyWithImpl<$Res>
    extends _$ProductCopyWithImpl<$Res, _$ProductImpl>
    implements _$$ProductImplCopyWith<$Res> {
  __$$ProductImplCopyWithImpl(
    _$ProductImpl _value,
    $Res Function(_$ProductImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? barcode = null,
    Object? name = null,
    Object? brand = freezed,
    Object? imageUrl = freezed,
    Object? nutrition = freezed,
    Object? ingredients = freezed,
    Object? categories = freezed,
    Object? country = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$ProductImpl(
        barcode: null == barcode
            ? _value.barcode
            : barcode // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        brand: freezed == brand
            ? _value.brand
            : brand // ignore: cast_nullable_to_non_nullable
                  as String?,
        imageUrl: freezed == imageUrl
            ? _value.imageUrl
            : imageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        nutrition: freezed == nutrition
            ? _value.nutrition
            : nutrition // ignore: cast_nullable_to_non_nullable
                  as Nutrition?,
        ingredients: freezed == ingredients
            ? _value._ingredients
            : ingredients // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        categories: freezed == categories
            ? _value._categories
            : categories // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        country: freezed == country
            ? _value.country
            : country // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$ProductImpl implements _Product {
  const _$ProductImpl({
    required this.barcode,
    required this.name,
    this.brand,
    this.imageUrl,
    this.nutrition,
    final List<String>? ingredients,
    final List<String>? categories,
    this.country,
    this.createdAt,
    this.updatedAt,
  }) : _ingredients = ingredients,
       _categories = categories;

  factory _$ProductImpl.fromJson(Map<String, dynamic> json) =>
      _$$ProductImplFromJson(json);

  /// EAN-13 (or GTIN) barcode — canonical product key.
  @override
  final String barcode;

  /// Product name, e.g. 'Maggi 2 Minute Noodles Masala'.
  @override
  final String name;

  /// Brand, e.g. 'Nestlé Maggi'.
  @override
  final String? brand;

  /// Packaging/label image URL.
  @override
  final String? imageUrl;

  /// Nutrition facts as reported on the label.
  @override
  final Nutrition? nutrition;

  /// Raw ingredient list from the label.
  final List<String>? _ingredients;

  /// Raw ingredient list from the label.
  @override
  List<String>? get ingredients {
    final value = _ingredients;
    if (value == null) return null;
    if (_ingredients is EqualUnmodifiableListView) return _ingredients;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Product categories (e.g. ['Instant Noodles', 'Snacks']).
  final List<String>? _categories;

  /// Product categories (e.g. ['Instant Noodles', 'Snacks']).
  @override
  List<String>? get categories {
    final value = _categories;
    if (value == null) return null;
    if (_categories is EqualUnmodifiableListView) return _categories;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Country of origin/manufacture, ISO 3166-1 alpha-2 (e.g. 'IN').
  @override
  final String? country;

  /// When the product record was first created (UTC).
  @override
  final DateTime? createdAt;

  /// When the product record was last updated (UTC).
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'Product(barcode: $barcode, name: $name, brand: $brand, imageUrl: $imageUrl, nutrition: $nutrition, ingredients: $ingredients, categories: $categories, country: $country, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ProductImpl &&
            (identical(other.barcode, barcode) || other.barcode == barcode) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.brand, brand) || other.brand == brand) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl) &&
            (identical(other.nutrition, nutrition) ||
                other.nutrition == nutrition) &&
            const DeepCollectionEquality().equals(
              other._ingredients,
              _ingredients,
            ) &&
            const DeepCollectionEquality().equals(
              other._categories,
              _categories,
            ) &&
            (identical(other.country, country) || other.country == country) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    barcode,
    name,
    brand,
    imageUrl,
    nutrition,
    const DeepCollectionEquality().hash(_ingredients),
    const DeepCollectionEquality().hash(_categories),
    country,
    createdAt,
    updatedAt,
  );

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ProductImplCopyWith<_$ProductImpl> get copyWith =>
      __$$ProductImplCopyWithImpl<_$ProductImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ProductImplToJson(this);
  }
}

abstract class _Product implements Product {
  const factory _Product({
    required final String barcode,
    required final String name,
    final String? brand,
    final String? imageUrl,
    final Nutrition? nutrition,
    final List<String>? ingredients,
    final List<String>? categories,
    final String? country,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$ProductImpl;

  factory _Product.fromJson(Map<String, dynamic> json) = _$ProductImpl.fromJson;

  /// EAN-13 (or GTIN) barcode — canonical product key.
  @override
  String get barcode;

  /// Product name, e.g. 'Maggi 2 Minute Noodles Masala'.
  @override
  String get name;

  /// Brand, e.g. 'Nestlé Maggi'.
  @override
  String? get brand;

  /// Packaging/label image URL.
  @override
  String? get imageUrl;

  /// Nutrition facts as reported on the label.
  @override
  Nutrition? get nutrition;

  /// Raw ingredient list from the label.
  @override
  List<String>? get ingredients;

  /// Product categories (e.g. ['Instant Noodles', 'Snacks']).
  @override
  List<String>? get categories;

  /// Country of origin/manufacture, ISO 3166-1 alpha-2 (e.g. 'IN').
  @override
  String? get country;

  /// When the product record was first created (UTC).
  @override
  DateTime? get createdAt;

  /// When the product record was last updated (UTC).
  @override
  DateTime? get updatedAt;

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ProductImplCopyWith<_$ProductImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
