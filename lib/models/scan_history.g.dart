// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_history.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ScanHistoryImpl _$$ScanHistoryImplFromJson(Map<String, dynamic> json) =>
    _$ScanHistoryImpl(
      userId: json['userId'] as String? ?? '',
      barcode: json['barcode'] as String,
      scanTime: DateTime.parse(json['scanTime'] as String),
      productName: json['productName'] as String?,
      image: json['image'] as String?,
      healthScore: json['healthScore'] == null
          ? null
          : HealthScore.fromJson(json['healthScore'] as Map<String, dynamic>),
      searchStatus:
          $enumDecodeNullable(_$SearchStatusEnumMap, json['searchStatus']) ??
          SearchStatus.found,
    );

Map<String, dynamic> _$$ScanHistoryImplToJson(_$ScanHistoryImpl instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'barcode': instance.barcode,
      'scanTime': instance.scanTime.toIso8601String(),
      'productName': instance.productName,
      'image': instance.image,
      'healthScore': instance.healthScore?.toJson(),
      'searchStatus': _$SearchStatusEnumMap[instance.searchStatus]!,
    };

const _$SearchStatusEnumMap = {
  SearchStatus.found: 'found',
  SearchStatus.notFound: 'notFound',
  SearchStatus.error: 'error',
};
