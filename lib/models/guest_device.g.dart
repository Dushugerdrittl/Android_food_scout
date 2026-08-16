// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'guest_device.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GuestDevice _$GuestDeviceFromJson(Map<String, dynamic> json) => GuestDevice(
  deviceId: json['deviceId'] as String,
  firstSeen: DateTime.parse(json['firstSeen'] as String),
  lastSeen: DateTime.parse(json['lastSeen'] as String),
  appVersion: json['appVersion'] as String?,
  platform: json['platform'] as String?,
  model: json['model'] as String?,
);

Map<String, dynamic> _$GuestDeviceToJson(GuestDevice instance) =>
    <String, dynamic>{
      'deviceId': instance.deviceId,
      'firstSeen': instance.firstSeen.toIso8601String(),
      'lastSeen': instance.lastSeen.toIso8601String(),
      'appVersion': instance.appVersion,
      'platform': instance.platform,
      'model': instance.model,
    };
