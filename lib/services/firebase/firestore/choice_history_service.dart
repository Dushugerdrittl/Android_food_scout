import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import '../../../models/user_choice.dart';
import '../../auth/auth_service.dart';

/// Syncs user choice history to Firestore (authenticated users only).
///
/// Firebase-backed anonymous and registered users sync under their own UID.
/// Local-only guests keep choice history in Hive.
/// Authenticated users sync to Firestore under `users/{uid}/choices/{choiceId}`.
class ChoiceHistoryService {
  ChoiceHistoryService({
    required FirebaseFirestore firestore,
    required AuthService authService,
  }) : _firestore = firestore, // ignore: prefer_initializing_formals
       _authService = authService; // ignore: prefer_initializing_formals

  final FirebaseFirestore _firestore;
  final AuthService _authService;

  /// Records a user choice to Firestore if authenticated.
  /// Returns [Success] if save succeeds or user is guest (no-op).
  Future<Result<void>> recordChoice(
    UserChoice choice, {
    String? ownerUid,
  }) async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) {
        if (ownerUid != null) {
          return const Failure(
            FirestoreFailure('The signed-in user changed before syncing choice.'),
          );
        }
        // Guest user: local storage only (no-op in this service)
        return const Success(null);
      }
      if (ownerUid != null && ownerUid != uid) {
        return const Failure(
          FirestoreFailure('Choice owner does not match the signed-in user.'),
        );
      }

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('choices')
          .doc(choice.id)
          .set(choice.toJson());

      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure('Failed to record choice: ${error.message}'));
    } catch (error) {
      return Failure(FirestoreFailure('Unexpected error recording choice: $error'));
    }
  }

  /// Retrieves all user choices from Firestore (authenticated users only).
  Future<Result<List<UserChoice>>> getUserChoices() async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) {
        return const Success([]);
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('choices')
          .orderBy('scannedAt', descending: true)
          .get();

      final choices = snapshot.docs
          .map((doc) => UserChoice.fromJson({...doc.data(), 'id': doc.id}))
          .toList();

      return Success(choices);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure('Failed to fetch choices: ${error.message}'));
    } catch (error) {
      return Failure(FirestoreFailure('Unexpected error fetching choices: $error'));
    }
  }

  /// Streams user choices from Firestore (authenticated users only).
  Stream<Result<List<UserChoice>>> watchUserChoices() {
    final uid = _authService.currentUID;
    if (uid == null || uid.isEmpty) {
      return Stream.value(const Success([]));
    }

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('choices')
        .orderBy('scannedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      try {
        final choices = snapshot.docs
            .map((doc) => UserChoice.fromJson({...doc.data(), 'id': doc.id}))
            .toList();
        return Success(choices);
      } catch (error) {
        return Failure(FirestoreFailure('Failed to parse choices: $error'));
      }
    });
  }

  /// Deletes a choice from Firestore (authenticated users only).
  Future<Result<void>> deleteChoice(String choiceId) async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) {
        return const Success(null);
      }

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('choices')
          .doc(choiceId)
          .delete();

      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure('Failed to delete choice: ${error.message}'));
    } catch (error) {
      return Failure(FirestoreFailure('Unexpected error deleting choice: $error'));
    }
  }

  /// Syncs all local choices to Firestore (batch operation for authenticated users).
  Future<Result<void>> syncChoicesToCloud(List<UserChoice> choices) async {
    try {
      final uid = _authService.currentUID;
      if (uid == null || uid.isEmpty) {
        return const Success(null);
      }

      final batch = _firestore.batch();
      for (final choice in choices) {
        final ref = _firestore
            .collection('users')
            .doc(uid)
            .collection('choices')
            .doc(choice.id);
        batch.set(ref, choice.toJson());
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
