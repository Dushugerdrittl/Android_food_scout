import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import '../../../models/user_preferences.dart';
import '../../auth/auth_service.dart';
import 'firestore_paths.dart';

/// Syncs per-account favorites, streak settings, and dietary preferences.
class UserPreferencesSyncService {
  UserPreferencesSyncService({
    required FirebaseFirestore firestore,
    required AuthService authService,
  }) : _firestore = firestore, // ignore: prefer_initializing_formals
       _authService = authService; // ignore: prefer_initializing_formals

  final FirebaseFirestore _firestore;
  final AuthService _authService;

  DocumentReference<Map<String, dynamic>> _document(String uid) =>
      _firestore.doc(FirestorePaths.userSettingsDocument(uid));

  Stream<Result<UserPreferences?>> watchUserPreferences() {
    final uid = _authService.currentUID;
    if (uid == null || uid.isEmpty) {
      return Stream.value(const Success(null));
    }

    return _document(uid).snapshots().map((snapshot) {
      try {
        final snapshotData = snapshot.data();
        if (snapshotData == null) return const Success(null);
        final data = Map<String, dynamic>.from(snapshotData);
        final updatedAt = data['updatedAt'];
        if (updatedAt is Timestamp) data['updatedAt'] = updatedAt.toDate();
        return Success(UserPreferences.fromFirestoreMap(data));
      } on Object catch (error) {
        return Failure(
          FirestoreFailure('Failed to parse user preferences: $error'),
        );
      }
    });
  }

  Future<Result<void>> saveUserPreferences(
    UserPreferences preferences, {
    required String ownerUid,
  }) async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty || uid != ownerUid) {
        return const Failure(
          FirestoreFailure(
            'The signed-in user changed before syncing preferences.',
          ),
        );
      }

      await _document(uid).set({
        ...preferences.toFirestoreMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(
        FirestoreFailure('Failed to sync user preferences: ${error.message}'),
      );
    } on Object catch (error) {
      return Failure(
        FirestoreFailure('Unexpected user preferences sync error: $error'),
      );
    }
  }
}
