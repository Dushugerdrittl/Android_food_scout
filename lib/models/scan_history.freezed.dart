// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'scan_history.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ScanHistory _$ScanHistoryFromJson(Map<String, dynamic> json) {
  return _ScanHistory.fromJson(json);
}

/// @nodoc
mixin _$ScanHistory {
  /// Owning user's UID. Empty for guest users.
  String get userId => throw _privateConstructorUsedError;

  /// EAN-13 (or GTIN) barcode of the scanned product.
  String get barcode => throw _privateConstructorUsedError;

  /// When the product was scanned (UTC).
  DateTime get scanTime => throw _privateConstructorUsedError;

  /// Product name as scanned, e.g. 'Maggi 2 Minute Noodles Masala'.
  String? get productName => throw _privateConstructorUsedError;

  /// Packaging/label image URL.
  String? get image => throw _privateConstructorUsedError;

  /// Health assessment computed at scan time.
  HealthScore? get healthScore => throw _privateConstructorUsedError;

  /// Outcome of the search (found / not found / error) — used to color-code
  /// history entries. Defaults to [SearchStatus.found] so existing records
  /// without this field render green.
  SearchStatus get searchStatus => throw _privateConstructorUsedError;

  /// Serializes this ScanHistory to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ScanHistory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ScanHistoryCopyWith<ScanHistory> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ScanHistoryCopyWith<$Res> {
  factory $ScanHistoryCopyWith(
    ScanHistory value,
    $Res Function(ScanHistory) then,
  ) = _$ScanHistoryCopyWithImpl<$Res, ScanHistory>;
  @useResult
  $Res call({
    String userId,
    String barcode,
    DateTime scanTime,
    String? productName,
    String? image,
    HealthScore? healthScore,
    SearchStatus searchStatus,
  });

  $HealthScoreCopyWith<$Res>? get healthScore;
}

/// @nodoc
class _$ScanHistoryCopyWithImpl<$Res, $Val extends ScanHistory>
    implements $ScanHistoryCopyWith<$Res> {
  _$ScanHistoryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ScanHistory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? barcode = null,
    Object? scanTime = null,
    Object? productName = freezed,
    Object? image = freezed,
    Object? healthScore = freezed,
    Object? searchStatus = null,
  }) {
    return _then(
      _value.copyWith(
            userId: null == userId
                ? _value.userId
                : userId // ignore: cast_nullable_to_non_nullable
                      as String,
            barcode: null == barcode
                ? _value.barcode
                : barcode // ignore: cast_nullable_to_non_nullable
                      as String,
            scanTime: null == scanTime
                ? _value.scanTime
                : scanTime // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            productName: freezed == productName
                ? _value.productName
                : productName // ignore: cast_nullable_to_non_nullable
                      as String?,
            image: freezed == image
                ? _value.image
                : image // ignore: cast_nullable_to_non_nullable
                      as String?,
            healthScore: freezed == healthScore
                ? _value.healthScore
                : healthScore // ignore: cast_nullable_to_non_nullable
                      as HealthScore?,
            searchStatus: null == searchStatus
                ? _value.searchStatus
                : searchStatus // ignore: cast_nullable_to_non_nullable
                      as SearchStatus,
          )
          as $Val,
    );
  }

  /// Create a copy of ScanHistory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $HealthScoreCopyWith<$Res>? get healthScore {
    if (_value.healthScore == null) {
      return null;
    }

    return $HealthScoreCopyWith<$Res>(_value.healthScore!, (value) {
      return _then(_value.copyWith(healthScore: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ScanHistoryImplCopyWith<$Res>
    implements $ScanHistoryCopyWith<$Res> {
  factory _$$ScanHistoryImplCopyWith(
    _$ScanHistoryImpl value,
    $Res Function(_$ScanHistoryImpl) then,
  ) = __$$ScanHistoryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String userId,
    String barcode,
    DateTime scanTime,
    String? productName,
    String? image,
    HealthScore? healthScore,
    SearchStatus searchStatus,
  });

  @override
  $HealthScoreCopyWith<$Res>? get healthScore;
}

/// @nodoc
class __$$ScanHistoryImplCopyWithImpl<$Res>
    extends _$ScanHistoryCopyWithImpl<$Res, _$ScanHistoryImpl>
    implements _$$ScanHistoryImplCopyWith<$Res> {
  __$$ScanHistoryImplCopyWithImpl(
    _$ScanHistoryImpl _value,
    $Res Function(_$ScanHistoryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ScanHistory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? barcode = null,
    Object? scanTime = null,
    Object? productName = freezed,
    Object? image = freezed,
    Object? healthScore = freezed,
    Object? searchStatus = null,
  }) {
    return _then(
      _$ScanHistoryImpl(
        userId: null == userId
            ? _value.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String,
        barcode: null == barcode
            ? _value.barcode
            : barcode // ignore: cast_nullable_to_non_nullable
                  as String,
        scanTime: null == scanTime
            ? _value.scanTime
            : scanTime // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        productName: freezed == productName
            ? _value.productName
            : productName // ignore: cast_nullable_to_non_nullable
                  as String?,
        image: freezed == image
            ? _value.image
            : image // ignore: cast_nullable_to_non_nullable
                  as String?,
        healthScore: freezed == healthScore
            ? _value.healthScore
            : healthScore // ignore: cast_nullable_to_non_nullable
                  as HealthScore?,
        searchStatus: null == searchStatus
            ? _value.searchStatus
            : searchStatus // ignore: cast_nullable_to_non_nullable
                  as SearchStatus,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _$ScanHistoryImpl implements _ScanHistory {
  const _$ScanHistoryImpl({
    this.userId = '',
    required this.barcode,
    required this.scanTime,
    this.productName,
    this.image,
    this.healthScore,
    this.searchStatus = SearchStatus.found,
  });

  factory _$ScanHistoryImpl.fromJson(Map<String, dynamic> json) =>
      _$$ScanHistoryImplFromJson(json);

  /// Owning user's UID. Empty for guest users.
  @override
  @JsonKey()
  final String userId;

  /// EAN-13 (or GTIN) barcode of the scanned product.
  @override
  final String barcode;

  /// When the product was scanned (UTC).
  @override
  final DateTime scanTime;

  /// Product name as scanned, e.g. 'Maggi 2 Minute Noodles Masala'.
  @override
  final String? productName;

  /// Packaging/label image URL.
  @override
  final String? image;

  /// Health assessment computed at scan time.
  @override
  final HealthScore? healthScore;

  /// Outcome of the search (found / not found / error) — used to color-code
  /// history entries. Defaults to [SearchStatus.found] so existing records
  /// without this field render green.
  @override
  @JsonKey()
  final SearchStatus searchStatus;

  @override
  String toString() {
    return 'ScanHistory(userId: $userId, barcode: $barcode, scanTime: $scanTime, productName: $productName, image: $image, healthScore: $healthScore, searchStatus: $searchStatus)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ScanHistoryImpl &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.barcode, barcode) || other.barcode == barcode) &&
            (identical(other.scanTime, scanTime) ||
                other.scanTime == scanTime) &&
            (identical(other.productName, productName) ||
                other.productName == productName) &&
            (identical(other.image, image) || other.image == image) &&
            (identical(other.healthScore, healthScore) ||
                other.healthScore == healthScore) &&
            (identical(other.searchStatus, searchStatus) ||
                other.searchStatus == searchStatus));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    userId,
    barcode,
    scanTime,
    productName,
    image,
    healthScore,
    searchStatus,
  );

  /// Create a copy of ScanHistory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ScanHistoryImplCopyWith<_$ScanHistoryImpl> get copyWith =>
      __$$ScanHistoryImplCopyWithImpl<_$ScanHistoryImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ScanHistoryImplToJson(this);
  }
}

abstract class _ScanHistory implements ScanHistory {
  const factory _ScanHistory({
    final String userId,
    required final String barcode,
    required final DateTime scanTime,
    final String? productName,
    final String? image,
    final HealthScore? healthScore,
    final SearchStatus searchStatus,
  }) = _$ScanHistoryImpl;

  factory _ScanHistory.fromJson(Map<String, dynamic> json) =
      _$ScanHistoryImpl.fromJson;

  /// Owning user's UID. Empty for guest users.
  @override
  String get userId;

  /// EAN-13 (or GTIN) barcode of the scanned product.
  @override
  String get barcode;

  /// When the product was scanned (UTC).
  @override
  DateTime get scanTime;

  /// Product name as scanned, e.g. 'Maggi 2 Minute Noodles Masala'.
  @override
  String? get productName;

  /// Packaging/label image URL.
  @override
  String? get image;

  /// Health assessment computed at scan time.
  @override
  HealthScore? get healthScore;

  /// Outcome of the search (found / not found / error) — used to color-code
  /// history entries. Defaults to [SearchStatus.found] so existing records
  /// without this field render green.
  @override
  SearchStatus get searchStatus;

  /// Create a copy of ScanHistory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ScanHistoryImplCopyWith<_$ScanHistoryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
