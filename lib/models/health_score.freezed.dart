// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_score.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

HealthScore _$HealthScoreFromJson(Map<String, dynamic> json) {
  return _HealthScore.fromJson(json);
}

/// @nodoc
mixin _$HealthScore {
  /// Overall health score (e.g. 0–100 scale).
  num? get overallScore => throw _privateConstructorUsedError;

  /// Positive findings, e.g. 'High fibre content'.
  List<String>? get positives => throw _privateConstructorUsedError;

  /// Warnings, e.g. 'High sodium (1320 mg per 100 g)'.
  List<String>? get warnings => throw _privateConstructorUsedError;

  /// Actionable recommendations, e.g. 'Consume in moderation'.
  List<String>? get recommendations => throw _privateConstructorUsedError;

  /// Serializes this HealthScore to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of HealthScore
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $HealthScoreCopyWith<HealthScore> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $HealthScoreCopyWith<$Res> {
  factory $HealthScoreCopyWith(
    HealthScore value,
    $Res Function(HealthScore) then,
  ) = _$HealthScoreCopyWithImpl<$Res, HealthScore>;
  @useResult
  $Res call({
    num? overallScore,
    List<String>? positives,
    List<String>? warnings,
    List<String>? recommendations,
  });
}

/// @nodoc
class _$HealthScoreCopyWithImpl<$Res, $Val extends HealthScore>
    implements $HealthScoreCopyWith<$Res> {
  _$HealthScoreCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of HealthScore
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? overallScore = freezed,
    Object? positives = freezed,
    Object? warnings = freezed,
    Object? recommendations = freezed,
  }) {
    return _then(
      _value.copyWith(
            overallScore: freezed == overallScore
                ? _value.overallScore
                : overallScore // ignore: cast_nullable_to_non_nullable
                      as num?,
            positives: freezed == positives
                ? _value.positives
                : positives // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            warnings: freezed == warnings
                ? _value.warnings
                : warnings // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            recommendations: freezed == recommendations
                ? _value.recommendations
                : recommendations // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$HealthScoreImplCopyWith<$Res>
    implements $HealthScoreCopyWith<$Res> {
  factory _$$HealthScoreImplCopyWith(
    _$HealthScoreImpl value,
    $Res Function(_$HealthScoreImpl) then,
  ) = __$$HealthScoreImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    num? overallScore,
    List<String>? positives,
    List<String>? warnings,
    List<String>? recommendations,
  });
}

/// @nodoc
class __$$HealthScoreImplCopyWithImpl<$Res>
    extends _$HealthScoreCopyWithImpl<$Res, _$HealthScoreImpl>
    implements _$$HealthScoreImplCopyWith<$Res> {
  __$$HealthScoreImplCopyWithImpl(
    _$HealthScoreImpl _value,
    $Res Function(_$HealthScoreImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of HealthScore
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? overallScore = freezed,
    Object? positives = freezed,
    Object? warnings = freezed,
    Object? recommendations = freezed,
  }) {
    return _then(
      _$HealthScoreImpl(
        overallScore: freezed == overallScore
            ? _value.overallScore
            : overallScore // ignore: cast_nullable_to_non_nullable
                  as num?,
        positives: freezed == positives
            ? _value._positives
            : positives // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        warnings: freezed == warnings
            ? _value._warnings
            : warnings // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        recommendations: freezed == recommendations
            ? _value._recommendations
            : recommendations // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$HealthScoreImpl implements _HealthScore {
  const _$HealthScoreImpl({
    this.overallScore,
    final List<String>? positives,
    final List<String>? warnings,
    final List<String>? recommendations,
  }) : _positives = positives,
       _warnings = warnings,
       _recommendations = recommendations;

  factory _$HealthScoreImpl.fromJson(Map<String, dynamic> json) =>
      _$$HealthScoreImplFromJson(json);

  /// Overall health score (e.g. 0–100 scale).
  @override
  final num? overallScore;

  /// Positive findings, e.g. 'High fibre content'.
  final List<String>? _positives;

  /// Positive findings, e.g. 'High fibre content'.
  @override
  List<String>? get positives {
    final value = _positives;
    if (value == null) return null;
    if (_positives is EqualUnmodifiableListView) return _positives;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Warnings, e.g. 'High sodium (1320 mg per 100 g)'.
  final List<String>? _warnings;

  /// Warnings, e.g. 'High sodium (1320 mg per 100 g)'.
  @override
  List<String>? get warnings {
    final value = _warnings;
    if (value == null) return null;
    if (_warnings is EqualUnmodifiableListView) return _warnings;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Actionable recommendations, e.g. 'Consume in moderation'.
  final List<String>? _recommendations;

  /// Actionable recommendations, e.g. 'Consume in moderation'.
  @override
  List<String>? get recommendations {
    final value = _recommendations;
    if (value == null) return null;
    if (_recommendations is EqualUnmodifiableListView) return _recommendations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  String toString() {
    return 'HealthScore(overallScore: $overallScore, positives: $positives, warnings: $warnings, recommendations: $recommendations)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$HealthScoreImpl &&
            (identical(other.overallScore, overallScore) ||
                other.overallScore == overallScore) &&
            const DeepCollectionEquality().equals(
              other._positives,
              _positives,
            ) &&
            const DeepCollectionEquality().equals(other._warnings, _warnings) &&
            const DeepCollectionEquality().equals(
              other._recommendations,
              _recommendations,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    overallScore,
    const DeepCollectionEquality().hash(_positives),
    const DeepCollectionEquality().hash(_warnings),
    const DeepCollectionEquality().hash(_recommendations),
  );

  /// Create a copy of HealthScore
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$HealthScoreImplCopyWith<_$HealthScoreImpl> get copyWith =>
      __$$HealthScoreImplCopyWithImpl<_$HealthScoreImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$HealthScoreImplToJson(this);
  }
}

abstract class _HealthScore implements HealthScore {
  const factory _HealthScore({
    final num? overallScore,
    final List<String>? positives,
    final List<String>? warnings,
    final List<String>? recommendations,
  }) = _$HealthScoreImpl;

  factory _HealthScore.fromJson(Map<String, dynamic> json) =
      _$HealthScoreImpl.fromJson;

  /// Overall health score (e.g. 0–100 scale).
  @override
  num? get overallScore;

  /// Positive findings, e.g. 'High fibre content'.
  @override
  List<String>? get positives;

  /// Warnings, e.g. 'High sodium (1320 mg per 100 g)'.
  @override
  List<String>? get warnings;

  /// Actionable recommendations, e.g. 'Consume in moderation'.
  @override
  List<String>? get recommendations;

  /// Create a copy of HealthScore
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$HealthScoreImplCopyWith<_$HealthScoreImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
