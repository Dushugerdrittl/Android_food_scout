// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ingredient.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Ingredient _$IngredientFromJson(Map<String, dynamic> json) {
  return _Ingredient.fromJson(json);
}

/// @nodoc
mixin _$Ingredient {
  /// Canonical ingredient identifier (E-number/INS where applicable).
  String get id => throw _privateConstructorUsedError;

  /// Common name, e.g. 'Citric acid'.
  String get name => throw _privateConstructorUsedError;

  /// Alternative names/synonyms.
  List<String>? get aliases => throw _privateConstructorUsedError;

  /// Simple-language explanation.
  String? get description => throw _privateConstructorUsedError;

  /// Known health effects.
  List<String>? get healthEffects => throw _privateConstructorUsedError;

  /// Risk classification label.
  String? get riskLevel => throw _privateConstructorUsedError;

  /// Whether this ingredient is a known allergen trigger.
  bool get isAllergen => throw _privateConstructorUsedError;

  /// Source references (URLs, standards, citations).
  List<String>? get references => throw _privateConstructorUsedError;

  /// Availability status of this ingredient in the product.
  IngredientStatus get status => throw _privateConstructorUsedError;

  /// Source of this ingredient data.
  IngredientSource get source => throw _privateConstructorUsedError;

  /// Confidence level (0.0-1.0) for this ingredient's accuracy.
  double? get confidence => throw _privateConstructorUsedError;

  /// When this ingredient data was last updated (UTC).
  DateTime? get lastUpdated => throw _privateConstructorUsedError;

  /// Verification status of this ingredient data.
  VerificationStatus get verificationStatus =>
      throw _privateConstructorUsedError;

  /// Serializes this Ingredient to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Ingredient
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $IngredientCopyWith<Ingredient> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $IngredientCopyWith<$Res> {
  factory $IngredientCopyWith(
    Ingredient value,
    $Res Function(Ingredient) then,
  ) = _$IngredientCopyWithImpl<$Res, Ingredient>;
  @useResult
  $Res call({
    String id,
    String name,
    List<String>? aliases,
    String? description,
    List<String>? healthEffects,
    String? riskLevel,
    bool isAllergen,
    List<String>? references,
    IngredientStatus status,
    IngredientSource source,
    double? confidence,
    DateTime? lastUpdated,
    VerificationStatus verificationStatus,
  });
}

/// @nodoc
class _$IngredientCopyWithImpl<$Res, $Val extends Ingredient>
    implements $IngredientCopyWith<$Res> {
  _$IngredientCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Ingredient
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? aliases = freezed,
    Object? description = freezed,
    Object? healthEffects = freezed,
    Object? riskLevel = freezed,
    Object? isAllergen = null,
    Object? references = freezed,
    Object? status = null,
    Object? source = null,
    Object? confidence = freezed,
    Object? lastUpdated = freezed,
    Object? verificationStatus = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            aliases: freezed == aliases
                ? _value.aliases
                : aliases // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            healthEffects: freezed == healthEffects
                ? _value.healthEffects
                : healthEffects // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            riskLevel: freezed == riskLevel
                ? _value.riskLevel
                : riskLevel // ignore: cast_nullable_to_non_nullable
                      as String?,
            isAllergen: null == isAllergen
                ? _value.isAllergen
                : isAllergen // ignore: cast_nullable_to_non_nullable
                      as bool,
            references: freezed == references
                ? _value.references
                : references // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as IngredientStatus,
            source: null == source
                ? _value.source
                : source // ignore: cast_nullable_to_non_nullable
                      as IngredientSource,
            confidence: freezed == confidence
                ? _value.confidence
                : confidence // ignore: cast_nullable_to_non_nullable
                      as double?,
            lastUpdated: freezed == lastUpdated
                ? _value.lastUpdated
                : lastUpdated // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            verificationStatus: null == verificationStatus
                ? _value.verificationStatus
                : verificationStatus // ignore: cast_nullable_to_non_nullable
                      as VerificationStatus,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$IngredientImplCopyWith<$Res>
    implements $IngredientCopyWith<$Res> {
  factory _$$IngredientImplCopyWith(
    _$IngredientImpl value,
    $Res Function(_$IngredientImpl) then,
  ) = __$$IngredientImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    List<String>? aliases,
    String? description,
    List<String>? healthEffects,
    String? riskLevel,
    bool isAllergen,
    List<String>? references,
    IngredientStatus status,
    IngredientSource source,
    double? confidence,
    DateTime? lastUpdated,
    VerificationStatus verificationStatus,
  });
}

/// @nodoc
class __$$IngredientImplCopyWithImpl<$Res>
    extends _$IngredientCopyWithImpl<$Res, _$IngredientImpl>
    implements _$$IngredientImplCopyWith<$Res> {
  __$$IngredientImplCopyWithImpl(
    _$IngredientImpl _value,
    $Res Function(_$IngredientImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Ingredient
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? aliases = freezed,
    Object? description = freezed,
    Object? healthEffects = freezed,
    Object? riskLevel = freezed,
    Object? isAllergen = null,
    Object? references = freezed,
    Object? status = null,
    Object? source = null,
    Object? confidence = freezed,
    Object? lastUpdated = freezed,
    Object? verificationStatus = null,
  }) {
    return _then(
      _$IngredientImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        aliases: freezed == aliases
            ? _value._aliases
            : aliases // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        healthEffects: freezed == healthEffects
            ? _value._healthEffects
            : healthEffects // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        riskLevel: freezed == riskLevel
            ? _value.riskLevel
            : riskLevel // ignore: cast_nullable_to_non_nullable
                  as String?,
        isAllergen: null == isAllergen
            ? _value.isAllergen
            : isAllergen // ignore: cast_nullable_to_non_nullable
                  as bool,
        references: freezed == references
            ? _value._references
            : references // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as IngredientStatus,
        source: null == source
            ? _value.source
            : source // ignore: cast_nullable_to_non_nullable
                  as IngredientSource,
        confidence: freezed == confidence
            ? _value.confidence
            : confidence // ignore: cast_nullable_to_non_nullable
                  as double?,
        lastUpdated: freezed == lastUpdated
            ? _value.lastUpdated
            : lastUpdated // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        verificationStatus: null == verificationStatus
            ? _value.verificationStatus
            : verificationStatus // ignore: cast_nullable_to_non_nullable
                  as VerificationStatus,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$IngredientImpl implements _Ingredient {
  const _$IngredientImpl({
    required this.id,
    required this.name,
    final List<String>? aliases,
    this.description,
    final List<String>? healthEffects,
    this.riskLevel,
    this.isAllergen = false,
    final List<String>? references,
    this.status = IngredientStatus.unknown,
    this.source = IngredientSource.unknown,
    this.confidence,
    this.lastUpdated,
    this.verificationStatus = VerificationStatus.unknown,
  }) : _aliases = aliases,
       _healthEffects = healthEffects,
       _references = references;

  factory _$IngredientImpl.fromJson(Map<String, dynamic> json) =>
      _$$IngredientImplFromJson(json);

  /// Canonical ingredient identifier (E-number/INS where applicable).
  @override
  final String id;

  /// Common name, e.g. 'Citric acid'.
  @override
  final String name;

  /// Alternative names/synonyms.
  final List<String>? _aliases;

  /// Alternative names/synonyms.
  @override
  List<String>? get aliases {
    final value = _aliases;
    if (value == null) return null;
    if (_aliases is EqualUnmodifiableListView) return _aliases;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Simple-language explanation.
  @override
  final String? description;

  /// Known health effects.
  final List<String>? _healthEffects;

  /// Known health effects.
  @override
  List<String>? get healthEffects {
    final value = _healthEffects;
    if (value == null) return null;
    if (_healthEffects is EqualUnmodifiableListView) return _healthEffects;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Risk classification label.
  @override
  final String? riskLevel;

  /// Whether this ingredient is a known allergen trigger.
  @override
  @JsonKey()
  final bool isAllergen;

  /// Source references (URLs, standards, citations).
  final List<String>? _references;

  /// Source references (URLs, standards, citations).
  @override
  List<String>? get references {
    final value = _references;
    if (value == null) return null;
    if (_references is EqualUnmodifiableListView) return _references;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Availability status of this ingredient in the product.
  @override
  @JsonKey()
  final IngredientStatus status;

  /// Source of this ingredient data.
  @override
  @JsonKey()
  final IngredientSource source;

  /// Confidence level (0.0-1.0) for this ingredient's accuracy.
  @override
  final double? confidence;

  /// When this ingredient data was last updated (UTC).
  @override
  final DateTime? lastUpdated;

  /// Verification status of this ingredient data.
  @override
  @JsonKey()
  final VerificationStatus verificationStatus;

  @override
  String toString() {
    return 'Ingredient(id: $id, name: $name, aliases: $aliases, description: $description, healthEffects: $healthEffects, riskLevel: $riskLevel, isAllergen: $isAllergen, references: $references, status: $status, source: $source, confidence: $confidence, lastUpdated: $lastUpdated, verificationStatus: $verificationStatus)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$IngredientImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            const DeepCollectionEquality().equals(other._aliases, _aliases) &&
            (identical(other.description, description) ||
                other.description == description) &&
            const DeepCollectionEquality().equals(
              other._healthEffects,
              _healthEffects,
            ) &&
            (identical(other.riskLevel, riskLevel) ||
                other.riskLevel == riskLevel) &&
            (identical(other.isAllergen, isAllergen) ||
                other.isAllergen == isAllergen) &&
            const DeepCollectionEquality().equals(
              other._references,
              _references,
            ) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.source, source) || other.source == source) &&
            (identical(other.confidence, confidence) ||
                other.confidence == confidence) &&
            (identical(other.lastUpdated, lastUpdated) ||
                other.lastUpdated == lastUpdated) &&
            (identical(other.verificationStatus, verificationStatus) ||
                other.verificationStatus == verificationStatus));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    const DeepCollectionEquality().hash(_aliases),
    description,
    const DeepCollectionEquality().hash(_healthEffects),
    riskLevel,
    isAllergen,
    const DeepCollectionEquality().hash(_references),
    status,
    source,
    confidence,
    lastUpdated,
    verificationStatus,
  );

  /// Create a copy of Ingredient
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$IngredientImplCopyWith<_$IngredientImpl> get copyWith =>
      __$$IngredientImplCopyWithImpl<_$IngredientImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$IngredientImplToJson(this);
  }
}

abstract class _Ingredient implements Ingredient {
  const factory _Ingredient({
    required final String id,
    required final String name,
    final List<String>? aliases,
    final String? description,
    final List<String>? healthEffects,
    final String? riskLevel,
    final bool isAllergen,
    final List<String>? references,
    final IngredientStatus status,
    final IngredientSource source,
    final double? confidence,
    final DateTime? lastUpdated,
    final VerificationStatus verificationStatus,
  }) = _$IngredientImpl;

  factory _Ingredient.fromJson(Map<String, dynamic> json) =
      _$IngredientImpl.fromJson;

  /// Canonical ingredient identifier (E-number/INS where applicable).
  @override
  String get id;

  /// Common name, e.g. 'Citric acid'.
  @override
  String get name;

  /// Alternative names/synonyms.
  @override
  List<String>? get aliases;

  /// Simple-language explanation.
  @override
  String? get description;

  /// Known health effects.
  @override
  List<String>? get healthEffects;

  /// Risk classification label.
  @override
  String? get riskLevel;

  /// Whether this ingredient is a known allergen trigger.
  @override
  bool get isAllergen;

  /// Source references (URLs, standards, citations).
  @override
  List<String>? get references;

  /// Availability status of this ingredient in the product.
  @override
  IngredientStatus get status;

  /// Source of this ingredient data.
  @override
  IngredientSource get source;

  /// Confidence level (0.0-1.0) for this ingredient's accuracy.
  @override
  double? get confidence;

  /// When this ingredient data was last updated (UTC).
  @override
  DateTime? get lastUpdated;

  /// Verification status of this ingredient data.
  @override
  VerificationStatus get verificationStatus;

  /// Create a copy of Ingredient
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$IngredientImplCopyWith<_$IngredientImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
