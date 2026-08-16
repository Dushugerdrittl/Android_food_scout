import 'package:json_annotation/json_annotation.dart';

part 'guest_device.g.dart';

/// Represents a guest device registered in Firestore for tracking.
///
/// This allows the app to know which devices have used guest mode,
/// even if the user never creates a full account.
@JsonSerializable()
class GuestDevice {
  const GuestDevice({
    required this.deviceId,
    required this.firstSeen,
    required this.lastSeen,
    this.appVersion,
    this.platform,
    this.model,
  });

  /// Unique device identifier (generated locally, stored in Hive).
  final String deviceId;

  /// When this device first used guest mode (server timestamp).
  final DateTime firstSeen;

  /// When this device was last active (server timestamp).
  final DateTime lastSeen;

  /// App version at registration time.
  final String? appVersion;

  /// Platform (android, ios, web, etc.).
  final String? platform;

  /// Device model (e.g., "Pixel 7", "iPhone 14").
  final String? model;

  factory GuestDevice.fromJson(Map<String, dynamic> json) =>
      _$GuestDeviceFromJson(json);

  Map<String, dynamic> toJson() => _$GuestDeviceToJson(this);

  GuestDevice copyWith({
    String? deviceId,
    DateTime? firstSeen,
    DateTime? lastSeen,
    String? appVersion,
    String? platform,
    String? model,
  }) {
    return GuestDevice(
      deviceId: deviceId ?? this.deviceId,
      firstSeen: firstSeen ?? this.firstSeen,
      lastSeen: lastSeen ?? this.lastSeen,
      appVersion: appVersion ?? this.appVersion,
      platform: platform ?? this.platform,
      model: model ?? this.model,
    );
  }
}