// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dietary_tag.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DietaryTag _$DietaryTagFromJson(Map<String, dynamic> json) {
  return _DietaryTag.fromJson(json);
}

/// @nodoc
mixin _$DietaryTag {
  /// NOVA processing classification (1-4).
  NovaGroup get novaGroup => throw _privateConstructorUsedError;

  /// Set of dietary preferences this product satisfies.
  Set<DietaryPreference> get dietaryFlags => throw _privateConstructorUsedError;

  /// List of allergen names found in the ingredient list.
  List<String> get allergens => throw _privateConstructorUsedError;

  /// List of high-risk additive codes (e.g. E102, E110) found in ingredients.
  List<String> get highRiskAdditives => throw _privateConstructorUsedError;

  /// Serializes this DietaryTag to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DietaryTag
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DietaryTagCopyWith<DietaryTag> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DietaryTagCopyWith<$Res> {
  factory $DietaryTagCopyWith(
    DietaryTag value,
    $Res Function(DietaryTag) then,
  ) = _$DietaryTagCopyWithImpl<$Res, DietaryTag>;
  @useResult
  $Res call({
    NovaGroup novaGroup,
    Set<DietaryPreference> dietaryFlags,
    List<String> allergens,
    List<String> highRiskAdditives,
  });
}

/// @nodoc
class _$DietaryTagCopyWithImpl<$Res, $Val extends DietaryTag>
    implements $DietaryTagCopyWith<$Res> {
  _$DietaryTagCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DietaryTag
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? novaGroup = null,
    Object? dietaryFlags = null,
    Object? allergens = null,
    Object? highRiskAdditives = null,
  }) {
    return _then(
      _value.copyWith(
            novaGroup: null == novaGroup
                ? _value.novaGroup
                : novaGroup // ignore: cast_nullable_to_non_nullable
                      as NovaGroup,
            dietaryFlags: null == dietaryFlags
                ? _value.dietaryFlags
                : dietaryFlags // ignore: cast_nullable_to_non_nullable
                      as Set<DietaryPreference>,
            allergens: null == allergens
                ? _value.allergens
                : allergens // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            highRiskAdditives: null == highRiskAdditives
                ? _value.highRiskAdditives
                : highRiskAdditives // ignore: cast_nullable_to_non_nullable
                      as List<String>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DietaryTagImplCopyWith<$Res>
    implements $DietaryTagCopyWith<$Res> {
  factory _$$DietaryTagImplCopyWith(
    _$DietaryTagImpl value,
    $Res Function(_$DietaryTagImpl) then,
  ) = __$$DietaryTagImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    NovaGroup novaGroup,
    Set<DietaryPreference> dietaryFlags,
    List<String> allergens,
    List<String> highRiskAdditives,
  });
}

/// @nodoc
class __$$DietaryTagImplCopyWithImpl<$Res>
    extends _$DietaryTagCopyWithImpl<$Res, _$DietaryTagImpl>
    implements _$$DietaryTagImplCopyWith<$Res> {
  __$$DietaryTagImplCopyWithImpl(
    _$DietaryTagImpl _value,
    $Res Function(_$DietaryTagImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DietaryTag
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? novaGroup = null,
    Object? dietaryFlags = null,
    Object? allergens = null,
    Object? highRiskAdditives = null,
  }) {
    return _then(
      _$DietaryTagImpl(
        novaGroup: null == novaGroup
            ? _value.novaGroup
            : novaGroup // ignore: cast_nullable_to_non_nullable
                  as NovaGroup,
        dietaryFlags: null == dietaryFlags
            ? _value._dietaryFlags
            : dietaryFlags // ignore: cast_nullable_to_non_nullable
                  as Set<DietaryPreference>,
        allergens: null == allergens
            ? _value._allergens
            : allergens // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        highRiskAdditives: null == highRiskAdditives
            ? _value._highRiskAdditives
            : highRiskAdditives // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$DietaryTagImpl implements _DietaryTag {
  const _$DietaryTagImpl({
    this.novaGroup = NovaGroup.unknown,
    final Set<DietaryPreference> dietaryFlags = const <DietaryPreference>{},
    final List<String> allergens = const <String>[],
    final List<String> highRiskAdditives = const <String>[],
  }) : _dietaryFlags = dietaryFlags,
       _allergens = allergens,
       _highRiskAdditives = highRiskAdditives;

  factory _$DietaryTagImpl.fromJson(Map<String, dynamic> json) =>
      _$$DietaryTagImplFromJson(json);

  /// NOVA processing classification (1-4).
  @override
  @JsonKey()
  final NovaGroup novaGroup;

  /// Set of dietary preferences this product satisfies.
  final Set<DietaryPreference> _dietaryFlags;

  /// Set of dietary preferences this product satisfies.
  @override
  @JsonKey()
  Set<DietaryPreference> get dietaryFlags {
    if (_dietaryFlags is EqualUnmodifiableSetView) return _dietaryFlags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableSetView(_dietaryFlags);
  }

  /// List of allergen names found in the ingredient list.
  final List<String> _allergens;

  /// List of allergen names found in the ingredient list.
  @override
  @JsonKey()
  List<String> get allergens {
    if (_allergens is EqualUnmodifiableListView) return _allergens;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_allergens);
  }

  /// List of high-risk additive codes (e.g. E102, E110) found in ingredients.
  final List<String> _highRiskAdditives;

  /// List of high-risk additive codes (e.g. E102, E110) found in ingredients.
  @override
  @JsonKey()
  List<String> get highRiskAdditives {
    if (_highRiskAdditives is EqualUnmodifiableListView)
      return _highRiskAdditives;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_highRiskAdditives);
  }

  @override
  String toString() {
    return 'DietaryTag(novaGroup: $novaGroup, dietaryFlags: $dietaryFlags, allergens: $allergens, highRiskAdditives: $highRiskAdditives)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DietaryTagImpl &&
            (identical(other.novaGroup, novaGroup) ||
                other.novaGroup == novaGroup) &&
            const DeepCollectionEquality().equals(
              other._dietaryFlags,
              _dietaryFlags,
            ) &&
            const DeepCollectionEquality().equals(
              other._allergens,
              _allergens,
            ) &&
            const DeepCollectionEquality().equals(
              other._highRiskAdditives,
              _highRiskAdditives,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    novaGroup,
    const DeepCollectionEquality().hash(_dietaryFlags),
    const DeepCollectionEquality().hash(_allergens),
    const DeepCollectionEquality().hash(_highRiskAdditives),
  );

  /// Create a copy of DietaryTag
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DietaryTagImplCopyWith<_$DietaryTagImpl> get copyWith =>
      __$$DietaryTagImplCopyWithImpl<_$DietaryTagImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DietaryTagImplToJson(this);
  }
}

abstract class _DietaryTag implements DietaryTag {
  const factory _DietaryTag({
    final NovaGroup novaGroup,
    final Set<DietaryPreference> dietaryFlags,
    final List<String> allergens,
    final List<String> highRiskAdditives,
  }) = _$DietaryTagImpl;

  factory _DietaryTag.fromJson(Map<String, dynamic> json) =
      _$DietaryTagImpl.fromJson;

  /// NOVA processing classification (1-4).
  @override
  NovaGroup get novaGroup;

  /// Set of dietary preferences this product satisfies.
  @override
  Set<DietaryPreference> get dietaryFlags;

  /// List of allergen names found in the ingredient list.
  @override
  List<String> get allergens;

  /// List of high-risk additive codes (e.g. E102, E110) found in ingredients.
  @override
  List<String> get highRiskAdditives;

  /// Create a copy of DietaryTag
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DietaryTagImplCopyWith<_$DietaryTagImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
