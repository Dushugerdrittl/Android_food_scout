// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_choice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UserChoice _$UserChoiceFromJson(Map<String, dynamic> json) {
  return _UserChoice.fromJson(json);
}

/// @nodoc
mixin _$UserChoice {
  /// Unique identifier (e.g., barcode or UUID).
  String get id => throw _privateConstructorUsedError;

  /// Product name at time of scan.
  String get productName => throw _privateConstructorUsedError;

  /// Health score (0–100) at time of scan, if available.
  int? get score => throw _privateConstructorUsedError;

  /// Ingredient risk level (high/moderate/low).
  String? get riskLevel => throw _privateConstructorUsedError;

  /// Timestamp when this choice or food log was recorded.
  DateTime get scannedAt => throw _privateConstructorUsedError;

  /// Optional notes or tags (e.g., "breakfast", "snack").
  String? get notes => throw _privateConstructorUsedError;

  /// Present only when the user explicitly logs this product as eaten.
  DateTime? get consumedAt => throw _privateConstructorUsedError;

  /// Amount consumed in grams; nutrition snapshots are normalized per 100 g.
  double? get consumedGrams => throw _privateConstructorUsedError;

  /// Nutrition facts captured when the food was logged.
  Nutrition? get nutrition => throw _privateConstructorUsedError;

  /// Serializes this UserChoice to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UserChoice
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserChoiceCopyWith<UserChoice> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserChoiceCopyWith<$Res> {
  factory $UserChoiceCopyWith(
    UserChoice value,
    $Res Function(UserChoice) then,
  ) = _$UserChoiceCopyWithImpl<$Res, UserChoice>;
  @useResult
  $Res call({
    String id,
    String productName,
    int? score,
    String? riskLevel,
    DateTime scannedAt,
    String? notes,
    DateTime? consumedAt,
    double? consumedGrams,
    Nutrition? nutrition,
  });

  $NutritionCopyWith<$Res>? get nutrition;
}

/// @nodoc
class _$UserChoiceCopyWithImpl<$Res, $Val extends UserChoice>
    implements $UserChoiceCopyWith<$Res> {
  _$UserChoiceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UserChoice
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? productName = null,
    Object? score = freezed,
    Object? riskLevel = freezed,
    Object? scannedAt = null,
    Object? notes = freezed,
    Object? consumedAt = freezed,
    Object? consumedGrams = freezed,
    Object? nutrition = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            productName: null == productName
                ? _value.productName
                : productName // ignore: cast_nullable_to_non_nullable
                      as String,
            score: freezed == score
                ? _value.score
                : score // ignore: cast_nullable_to_non_nullable
                      as int?,
            riskLevel: freezed == riskLevel
                ? _value.riskLevel
                : riskLevel // ignore: cast_nullable_to_non_nullable
                      as String?,
            scannedAt: null == scannedAt
                ? _value.scannedAt
                : scannedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
            consumedAt: freezed == consumedAt
                ? _value.consumedAt
                : consumedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            consumedGrams: freezed == consumedGrams
                ? _value.consumedGrams
                : consumedGrams // ignore: cast_nullable_to_non_nullable
                      as double?,
            nutrition: freezed == nutrition
                ? _value.nutrition
                : nutrition // ignore: cast_nullable_to_non_nullable
                      as Nutrition?,
          )
          as $Val,
    );
  }

  /// Create a copy of UserChoice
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
abstract class _$$UserChoiceImplCopyWith<$Res>
    implements $UserChoiceCopyWith<$Res> {
  factory _$$UserChoiceImplCopyWith(
    _$UserChoiceImpl value,
    $Res Function(_$UserChoiceImpl) then,
  ) = __$$UserChoiceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String productName,
    int? score,
    String? riskLevel,
    DateTime scannedAt,
    String? notes,
    DateTime? consumedAt,
    double? consumedGrams,
    Nutrition? nutrition,
  });

  @override
  $NutritionCopyWith<$Res>? get nutrition;
}

/// @nodoc
class __$$UserChoiceImplCopyWithImpl<$Res>
    extends _$UserChoiceCopyWithImpl<$Res, _$UserChoiceImpl>
    implements _$$UserChoiceImplCopyWith<$Res> {
  __$$UserChoiceImplCopyWithImpl(
    _$UserChoiceImpl _value,
    $Res Function(_$UserChoiceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UserChoice
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? productName = null,
    Object? score = freezed,
    Object? riskLevel = freezed,
    Object? scannedAt = null,
    Object? notes = freezed,
    Object? consumedAt = freezed,
    Object? consumedGrams = freezed,
    Object? nutrition = freezed,
  }) {
    return _then(
      _$UserChoiceImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        productName: null == productName
            ? _value.productName
            : productName // ignore: cast_nullable_to_non_nullable
                  as String,
        score: freezed == score
            ? _value.score
            : score // ignore: cast_nullable_to_non_nullable
                  as int?,
        riskLevel: freezed == riskLevel
            ? _value.riskLevel
            : riskLevel // ignore: cast_nullable_to_non_nullable
                  as String?,
        scannedAt: null == scannedAt
            ? _value.scannedAt
            : scannedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
        consumedAt: freezed == consumedAt
            ? _value.consumedAt
            : consumedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        consumedGrams: freezed == consumedGrams
            ? _value.consumedGrams
            : consumedGrams // ignore: cast_nullable_to_non_nullable
                  as double?,
        nutrition: freezed == nutrition
            ? _value.nutrition
            : nutrition // ignore: cast_nullable_to_non_nullable
                  as Nutrition?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$UserChoiceImpl implements _UserChoice {
  const _$UserChoiceImpl({
    required this.id,
    required this.productName,
    required this.score,
    required this.riskLevel,
    required this.scannedAt,
    this.notes,
    this.consumedAt,
    this.consumedGrams,
    this.nutrition,
  });

  factory _$UserChoiceImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserChoiceImplFromJson(json);

  /// Unique identifier (e.g., barcode or UUID).
  @override
  final String id;

  /// Product name at time of scan.
  @override
  final String productName;

  /// Health score (0–100) at time of scan, if available.
  @override
  final int? score;

  /// Ingredient risk level (high/moderate/low).
  @override
  final String? riskLevel;

  /// Timestamp when this choice or food log was recorded.
  @override
  final DateTime scannedAt;

  /// Optional notes or tags (e.g., "breakfast", "snack").
  @override
  final String? notes;

  /// Present only when the user explicitly logs this product as eaten.
  @override
  final DateTime? consumedAt;

  /// Amount consumed in grams; nutrition snapshots are normalized per 100 g.
  @override
  final double? consumedGrams;

  /// Nutrition facts captured when the food was logged.
  @override
  final Nutrition? nutrition;

  @override
  String toString() {
    return 'UserChoice(id: $id, productName: $productName, score: $score, riskLevel: $riskLevel, scannedAt: $scannedAt, notes: $notes, consumedAt: $consumedAt, consumedGrams: $consumedGrams, nutrition: $nutrition)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserChoiceImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.productName, productName) ||
                other.productName == productName) &&
            (identical(other.score, score) || other.score == score) &&
            (identical(other.riskLevel, riskLevel) ||
                other.riskLevel == riskLevel) &&
            (identical(other.scannedAt, scannedAt) ||
                other.scannedAt == scannedAt) &&
            (identical(other.notes, notes) || other.notes == notes) &&
            (identical(other.consumedAt, consumedAt) ||
                other.consumedAt == consumedAt) &&
            (identical(other.consumedGrams, consumedGrams) ||
                other.consumedGrams == consumedGrams) &&
            (identical(other.nutrition, nutrition) ||
                other.nutrition == nutrition));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    productName,
    score,
    riskLevel,
    scannedAt,
    notes,
    consumedAt,
    consumedGrams,
    nutrition,
  );

  /// Create a copy of UserChoice
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserChoiceImplCopyWith<_$UserChoiceImpl> get copyWith =>
      __$$UserChoiceImplCopyWithImpl<_$UserChoiceImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserChoiceImplToJson(this);
  }
}

abstract class _UserChoice implements UserChoice {
  const factory _UserChoice({
    required final String id,
    required final String productName,
    required final int? score,
    required final String? riskLevel,
    required final DateTime scannedAt,
    final String? notes,
    final DateTime? consumedAt,
    final double? consumedGrams,
    final Nutrition? nutrition,
  }) = _$UserChoiceImpl;

  factory _UserChoice.fromJson(Map<String, dynamic> json) =
      _$UserChoiceImpl.fromJson;

  /// Unique identifier (e.g., barcode or UUID).
  @override
  String get id;

  /// Product name at time of scan.
  @override
  String get productName;

  /// Health score (0–100) at time of scan, if available.
  @override
  int? get score;

  /// Ingredient risk level (high/moderate/low).
  @override
  String? get riskLevel;

  /// Timestamp when this choice or food log was recorded.
  @override
  DateTime get scannedAt;

  /// Optional notes or tags (e.g., "breakfast", "snack").
  @override
  String? get notes;

  /// Present only when the user explicitly logs this product as eaten.
  @override
  DateTime? get consumedAt;

  /// Amount consumed in grams; nutrition snapshots are normalized per 100 g.
  @override
  double? get consumedGrams;

  /// Nutrition facts captured when the food was logged.
  @override
  Nutrition? get nutrition;

  /// Create a copy of UserChoice
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserChoiceImplCopyWith<_$UserChoiceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
