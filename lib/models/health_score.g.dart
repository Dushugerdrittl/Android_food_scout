// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_score.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$HealthScoreImpl _$$HealthScoreImplFromJson(Map<String, dynamic> json) =>
    _$HealthScoreImpl(
      overallScore: json['overallScore'] as num?,
      positives: (json['positives'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      warnings: (json['warnings'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$$HealthScoreImplToJson(_$HealthScoreImpl instance) =>
    <String, dynamic>{
      'overallScore': instance.overallScore,
      'positives': instance.positives,
      'warnings': instance.warnings,
      'recommendations': instance.recommendations,
    };
