import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import '../../../domain/entities/scan_record.dart';
import '../../../models/scan_history.dart';
import '../../../shared/enums/search_status.dart';
import '../../auth/auth_service.dart';
import '../../cache/offline_cache_database.dart';
import './converters/scan_record_converter.dart';

/// Syncs scan history to Firestore.
///
/// Firebase-backed identities, including anonymous users, write to their own
/// `users/{uid}/scans/{scanId}` collection. Local-only guests remain on-device.
class ScanHistorySyncService {
  ScanHistorySyncService({
    required FirebaseFirestore firestore,
    required AuthService authService,
  }) : _firestore = firestore, // ignore: prefer_initializing_formals
       _authService = authService; // ignore: prefer_initializing_formals

  static const _deviceIdKey = 'scan_sync_device_id';

  final FirebaseFirestore _firestore;
  final AuthService _authService;

  static String keyOf(ScanHistory scan) =>
      scan.scanTime.toUtc().microsecondsSinceEpoch.toString();

  Future<String> _deviceId() async {
    try {
      final db = OfflineCacheDatabase.instance;
      if (!db.isInitialized) return _fallbackDeviceId();
      final existing = db.settings.get(_deviceIdKey) as String?;
      if (existing != null && existing.isNotEmpty) return existing;
      final generated = _generateDeviceId();
      await db.settings.put(_deviceIdKey, generated);
      return generated;
    } catch (_) {
      return _fallbackDeviceId();
    }
  }

  static String _fallbackDeviceId() =>
      'device-${DateTime.now().microsecondsSinceEpoch}';

  static String _generateDeviceId() =>
      'device-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  static ScanRecord toRecord(ScanHistory scan) => ScanRecord(
    barcode: scan.barcode,
    scannedAt: scan.scanTime,
    method: ScanMethod.camera,
    product: null,
    userId: scan.userId,
    productName: scan.productName,
    image: scan.image,
    healthScore: scan.healthScore,
    searchStatus: scan.searchStatus,
  );

  static ScanHistory toHistory(ScanRecord record, String uid) => ScanHistory(
    userId: record.userId ?? uid,
    barcode: record.barcode,
    scanTime: record.scannedAt,
    productName: record.productName,
    image: record.image,
    healthScore: record.healthScore,
    searchStatus: record.searchStatus ?? SearchStatus.found,
  );

  /// Records a single scan to Firestore.
  ///
  /// Uses a deterministic doc ID (`scanTime.microsecondsSinceEpoch`) so the
  /// write is idempotent: re-recording the same scan overwrites instead of
  /// duplicating.
  Future<Result<void>> recordScan(ScanHistory scan) async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) {
        if (scan.userId.isNotEmpty) {
          return const Failure(
            FirestoreFailure('The signed-in user changed before syncing scan.'),
          );
        }
        return const Success(null);
      }
      if (scan.userId != uid) {
        return const Failure(
          FirestoreFailure('Scan owner does not match the signed-in user.'),
        );
      }

      final map = const ScanRecordConverter().toMap(toRecord(scan));
      map['syncedAt'] = FieldValue.serverTimestamp();
      map['deviceId'] = await _deviceId();

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('scans')
          .doc(keyOf(scan))
          .set(map, SetOptions(merge: true));

      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(
        FirestoreFailure('Failed to record scan: ${error.message}'),
      );
    } catch (error) {
      return Failure(
        FirestoreFailure('Unexpected error recording scan: $error'),
      );
    }
  }

  /// Retrieves all user scans from Firestore, newest first.
  Future<Result<List<ScanHistory>>> getUserScans() async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) return const Success([]);

      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('scans')
          .orderBy('scannedAt', descending: true)
          .get();

      final converter = const ScanRecordConverter();
      final scans = snapshot.docs
          .map(
            (doc) => toHistory(
              converter.fromMap(doc.data(), documentId: doc.id),
              uid,
            ),
          )
          .toList();

      return Success(scans);
    } on FirebaseException catch (error) {
      return Failure(
        FirestoreFailure('Failed to fetch scans: ${error.message}'),
      );
    } catch (error) {
      return Failure(
        FirestoreFailure('Unexpected error fetching scans: $error'),
      );
    }
  }

  /// Streams user scans from Firestore.
  Stream<Result<List<ScanHistory>>> watchUserScans() {
    final uid = _authService.currentUID;
    if (uid == null || uid.isEmpty) {
      return Stream.value(const Success([]));
    }

    final converter = const ScanRecordConverter();
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('scans')
        .orderBy('scannedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          try {
            final scans = snapshot.docs
                .map(
                  (doc) => toHistory(
                    converter.fromMap(doc.data(), documentId: doc.id),
                    uid,
                  ),
                )
                .toList();
            return Success(scans);
          } catch (error) {
            return Failure(FirestoreFailure('Failed to parse scans: $error'));
          }
        });
  }

  /// Bulk-syncs local scans to Firestore.
  ///
  /// Uses the same deterministic doc IDs as [recordScan], so already-synced
  /// scans are silently overwritten rather than duplicated.
  Future<Result<void>> syncScansToCloud(List<ScanHistory> scans) async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) {
        if (scans.any((scan) => scan.userId.isNotEmpty)) {
          return const Failure(
            FirestoreFailure(
              'The signed-in user changed before syncing scans.',
            ),
          );
        }
        return const Success(null);
      }
      if (scans.any((scan) => scan.userId != uid)) {
        return const Failure(
          FirestoreFailure('A scan owner does not match the signed-in user.'),
        );
      }

      final batch = _firestore.batch();
      final converter = const ScanRecordConverter();
      final deviceId = await _deviceId();
      for (final scan in scans) {
        final docRef = _firestore
            .collection('users')
            .doc(uid)
            .collection('scans')
            .doc(keyOf(scan));
        final map = converter.toMap(toRecord(scan));
        map['syncedAt'] = FieldValue.serverTimestamp();
        map['deviceId'] = deviceId;
        batch.set(docRef, map, SetOptions(merge: true));
      }

      await batch.commit();
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure('Sync failed: ${error.message}'));
    } catch (error) {
      return Failure(FirestoreFailure('Unexpected sync error: $error'));
    }
  }
}
