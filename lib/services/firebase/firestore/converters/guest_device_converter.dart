import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../models/guest_device.dart';
import '../firestore_converter.dart';

/// [FirestoreConverter] for [GuestDevice].
///
/// Guest devices are tracked in a top-level `guest_devices/{deviceId}` collection
/// for analytics and device registration purposes.
class GuestDeviceConverter implements FirestoreConverter<GuestDevice> {
  const GuestDeviceConverter();

  @override
  GuestDevice fromMap(Map<String, dynamic> map, {String? documentId}) {
    if (documentId == null) {
      throw const FormatException('GuestDevice documentId is required');
    }
    return GuestDevice(
      deviceId: documentId,
      firstSeen: (map['firstSeen'] as Timestamp).toDate(),
      lastSeen: (map['lastSeen'] as Timestamp).toDate(),
      appVersion: map['appVersion'] as String?,
      platform: map['platform'] as String?,
      model: map['model'] as String?,
    );
  }

  @override
  Map<String, dynamic> toMap(GuestDevice model) {
    return {
      'firstSeen': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
      'appVersion': model.appVersion,
      'platform': model.platform,
      'model': model.model,
    };
  }

  /// Creates a map for updating only the lastSeen field.
  Map<String, dynamic> toUpdateMap() {
    return {
      'lastSeen': FieldValue.serverTimestamp(),
    };
  }
}