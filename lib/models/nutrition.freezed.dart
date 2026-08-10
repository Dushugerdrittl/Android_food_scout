// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'nutrition.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Nutrition _$NutritionFromJson(Map<String, dynamic> json) {
  return _Nutrition.fromJson(json);
}

/// @nodoc
mixin _$Nutrition {
  /// Energy in kilocalories.
  double? get calories => throw _privateConstructorUsedError;

  /// Protein in grams.
  double? get protein => throw _privateConstructorUsedError;

  /// Total fat in grams.
  double? get fat => throw _privateConstructorUsedError;

  /// Saturated fat in grams.
  double? get saturatedFat => throw _privateConstructorUsedError;

  /// Total carbohydrates in grams.
  double? get carbohydrates => throw _privateConstructorUsedError;

  /// Sugars in grams.
  double? get sugar => throw _privateConstructorUsedError;

  /// Dietary fibre in grams.
  double? get fiber => throw _privateConstructorUsedError;

  /// Sodium in milligrams.
  double? get sodium => throw _privateConstructorUsedError;

  /// Label serving-size descriptor, e.g. '100 g', '1 packet (50 g)'.
  String? get servingSize => throw _privateConstructorUsedError;

  /// Serializes this Nutrition to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Nutrition
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $NutritionCopyWith<Nutrition> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NutritionCopyWith<$Res> {
  factory $NutritionCopyWith(Nutrition value, $Res Function(Nutrition) then) =
      _$NutritionCopyWithImpl<$Res, Nutrition>;
  @useResult
  $Res call({
    double? calories,
    double? protein,
    double? fat,
    double? saturatedFat,
    double? carbohydrates,
    double? sugar,
    double? fiber,
    double? sodium,
    String? servingSize,
  });
}

/// @nodoc
class _$NutritionCopyWithImpl<$Res, $Val extends Nutrition>
    implements $NutritionCopyWith<$Res> {
  _$NutritionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Nutrition
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? calories = freezed,
    Object? protein = freezed,
    Object? fat = freezed,
    Object? saturatedFat = freezed,
    Object? carbohydrates = freezed,
    Object? sugar = freezed,
    Object? fiber = freezed,
    Object? sodium = freezed,
    Object? servingSize = freezed,
  }) {
    return _then(
      _value.copyWith(
            calories: freezed == calories
                ? _value.calories
                : calories // ignore: cast_nullable_to_non_nullable
                      as double?,
            protein: freezed == protein
                ? _value.protein
                : protein // ignore: cast_nullable_to_non_nullable
                      as double?,
            fat: freezed == fat
                ? _value.fat
                : fat // ignore: cast_nullable_to_non_nullable
                      as double?,
            saturatedFat: freezed == saturatedFat
                ? _value.saturatedFat
                : saturatedFat // ignore: cast_nullable_to_non_nullable
                      as double?,
            carbohydrates: freezed == carbohydrates
                ? _value.carbohydrates
                : carbohydrates // ignore: cast_nullable_to_non_nullable
                      as double?,
            sugar: freezed == sugar
                ? _value.sugar
                : sugar // ignore: cast_nullable_to_non_nullable
                      as double?,
            fiber: freezed == fiber
                ? _value.fiber
                : fiber // ignore: cast_nullable_to_non_nullable
                      as double?,
            sodium: freezed == sodium
                ? _value.sodium
                : sodium // ignore: cast_nullable_to_non_nullable
                      as double?,
            servingSize: freezed == servingSize
                ? _value.servingSize
                : servingSize // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$NutritionImplCopyWith<$Res>
    implements $NutritionCopyWith<$Res> {
  factory _$$NutritionImplCopyWith(
    _$NutritionImpl value,
    $Res Function(_$NutritionImpl) then,
  ) = __$$NutritionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    double? calories,
    double? protein,
    double? fat,
    double? saturatedFat,
    double? carbohydrates,
    double? sugar,
    double? fiber,
    double? sodium,
    String? servingSize,
  });
}

/// @nodoc
class __$$NutritionImplCopyWithImpl<$Res>
    extends _$NutritionCopyWithImpl<$Res, _$NutritionImpl>
    implements _$$NutritionImplCopyWith<$Res> {
  __$$NutritionImplCopyWithImpl(
    _$NutritionImpl _value,
    $Res Function(_$NutritionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Nutrition
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? calories = freezed,
    Object? protein = freezed,
    Object? fat = freezed,
    Object? saturatedFat = freezed,
    Object? carbohydrates = freezed,
    Object? sugar = freezed,
    Object? fiber = freezed,
    Object? sodium = freezed,
    Object? servingSize = freezed,
  }) {
    return _then(
      _$NutritionImpl(
        calories: freezed == calories
            ? _value.calories
            : calories // ignore: cast_nullable_to_non_nullable
                  as double?,
        protein: freezed == protein
            ? _value.protein
            : protein // ignore: cast_nullable_to_non_nullable
                  as double?,
        fat: freezed == fat
            ? _value.fat
            : fat // ignore: cast_nullable_to_non_nullable
                  as double?,
        saturatedFat: freezed == saturatedFat
            ? _value.saturatedFat
            : saturatedFat // ignore: cast_nullable_to_non_nullable
                  as double?,
        carbohydrates: freezed == carbohydrates
            ? _value.carbohydrates
            : carbohydrates // ignore: cast_nullable_to_non_nullable
                  as double?,
        sugar: freezed == sugar
            ? _value.sugar
            : sugar // ignore: cast_nullable_to_non_nullable
                  as double?,
        fiber: freezed == fiber
            ? _value.fiber
            : fiber // ignore: cast_nullable_to_non_nullable
                  as double?,
        sodium: freezed == sodium
            ? _value.sodium
            : sodium // ignore: cast_nullable_to_non_nullable
                  as double?,
        servingSize: freezed == servingSize
            ? _value.servingSize
            : servingSize // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$NutritionImpl implements _Nutrition {
  const _$NutritionImpl({
    this.calories,
    this.protein,
    this.fat,
    this.saturatedFat,
    this.carbohydrates,
    this.sugar,
    this.fiber,
    this.sodium,
    this.servingSize,
  });

  factory _$NutritionImpl.fromJson(Map<String, dynamic> json) =>
      _$$NutritionImplFromJson(json);

  /// Energy in kilocalories.
  @override
  final double? calories;

  /// Protein in grams.
  @override
  final double? protein;

  /// Total fat in grams.
  @override
  final double? fat;

  /// Saturated fat in grams.
  @override
  final double? saturatedFat;

  /// Total carbohydrates in grams.
  @override
  final double? carbohydrates;

  /// Sugars in grams.
  @override
  final double? sugar;

  /// Dietary fibre in grams.
  @override
  final double? fiber;

  /// Sodium in milligrams.
  @override
  final double? sodium;

  /// Label serving-size descriptor, e.g. '100 g', '1 packet (50 g)'.
  @override
  final String? servingSize;

  @override
  String toString() {
    return 'Nutrition(calories: $calories, protein: $protein, fat: $fat, saturatedFat: $saturatedFat, carbohydrates: $carbohydrates, sugar: $sugar, fiber: $fiber, sodium: $sodium, servingSize: $servingSize)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NutritionImpl &&
            (identical(other.calories, calories) ||
                other.calories == calories) &&
            (identical(other.protein, protein) || other.protein == protein) &&
            (identical(other.fat, fat) || other.fat == fat) &&
            (identical(other.saturatedFat, saturatedFat) ||
                other.saturatedFat == saturatedFat) &&
            (identical(other.carbohydrates, carbohydrates) ||
                other.carbohydrates == carbohydrates) &&
            (identical(other.sugar, sugar) || other.sugar == sugar) &&
            (identical(other.fiber, fiber) || other.fiber == fiber) &&
            (identical(other.sodium, sodium) || other.sodium == sodium) &&
            (identical(other.servingSize, servingSize) ||
                other.servingSize == servingSize));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    calories,
    protein,
    fat,
    saturatedFat,
    carbohydrates,
    sugar,
    fiber,
    sodium,
    servingSize,
  );

  /// Create a copy of Nutrition
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NutritionImplCopyWith<_$NutritionImpl> get copyWith =>
      __$$NutritionImplCopyWithImpl<_$NutritionImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$NutritionImplToJson(this);
  }
}

abstract class _Nutrition implements Nutrition {
  const factory _Nutrition({
    final double? calories,
    final double? protein,
    final double? fat,
    final double? saturatedFat,
    final double? carbohydrates,
    final double? sugar,
    final double? fiber,
    final double? sodium,
    final String? servingSize,
  }) = _$NutritionImpl;

  factory _Nutrition.fromJson(Map<String, dynamic> json) =
      _$NutritionImpl.fromJson;

  /// Energy in kilocalories.
  @override
  double? get calories;

  /// Protein in grams.
  @override
  double? get protein;

  /// Total fat in grams.
  @override
  double? get fat;

  /// Saturated fat in grams.
  @override
  double? get saturatedFat;

  /// Total carbohydrates in grams.
  @override
  double? get carbohydrates;

  /// Sugars in grams.
  @override
  double? get sugar;

  /// Dietary fibre in grams.
  @override
  double? get fiber;

  /// Sodium in milligrams.
  @override
  double? get sodium;

  /// Label serving-size descriptor, e.g. '100 g', '1 packet (50 g)'.
  @override
  String? get servingSize;

  /// Create a copy of Nutrition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NutritionImplCopyWith<_$NutritionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
