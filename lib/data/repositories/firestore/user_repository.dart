import '../../../core/utils/result.dart';
import '../../../domain/entities/auth_user.dart';

/// Firestore repository contract for the `users/{uid}` collection.
///
/// Data-layer contract operating on the [AuthUser] entity (document ID is the
/// auth UID). No implementation here — Firestore implementations are wired via
/// Riverpod providers.
abstract interface class UserRepository {
  /// Reads a user profile by auth UID.
  ///
  /// Returns `Success(null)` when no document exists.
  Future<Result<AuthUser?>> getUser(String uid);

  /// Creates or overwrites the `users/{uid}` profile document.
  Future<Result<void>> saveUser(AuthUser user);

  /// Deletes the `users/{uid}` profile document. No-op when absent.
  Future<Result<void>> deleteUser(String uid);

  /// Whether a user profile document exists.
  Future<Result<bool>> userExists(String uid);
}