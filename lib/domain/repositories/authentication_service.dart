import '../../core/utils/result.dart';
import '../entities/auth_user.dart';

/// Contract for authentication.
///
/// Lives in `domain/repositories/` so presentation depends on an interface,
/// not a vendor SDK. The Firebase implementation maps `User` → [AuthUser]
/// behind this contract — swapping Firebase Auth for another backend is a
/// single-file change (ADR-15).
abstract interface class AuthenticationService {
  /// Emits the current auth state. Emits `null` when signed out.
  ///
  /// Use this stream to drive UI state (signed-in vs signed-out) without
  /// polling. Broadcasts on every sign-in/out and profile change.
  Stream<AuthUser?> get authStateChanges;

  /// The currently signed-in user, or `null` when signed out.
  AuthUser? get currentUser;

  /// True when a signed-in user exists and their session is active.
  bool get isSignedIn;

  /// Signs in as an anonymous (guest) user.
  ///
  /// Anonymous sessions can be upgraded to email/Google later (link flow),
  /// preserving scan history attached to the guest UID. Returns a failure
  /// rather than replacing an already signed-in account.
  Future<Result<AuthUser>> signInAnonymously();

  /// Signs out the current user. No-op when already signed out.
  Future<Result<void>> signOut();

  /// Signs out of Firebase and switches to a separate local-only guest.
  ///
  /// Existing account data remains associated with that Firebase UID.
  Future<Result<void>> switchToGuest();

  // ── Prepared architectures (service layer ready; UI in Phase 3) ─────

  /// Signs in with email + password.
  ///
  /// When replacing an anonymous session, [confirmAccountSwitch] must be true
  /// after the user has been warned that guest history will not be merged.
  Future<Result<AuthUser>> signInWithEmail(
    String email,
    String password, {
    bool confirmAccountSwitch = false,
  });

  /// Creates a new email + password account and signs in.
  Future<Result<AuthUser>> signUpWithEmail(
    String email,
    String password, {
    bool confirmAccountSwitch = false,
  });

  /// Signs in with Google OAuth.
  ///
  /// Requires the Android OAuth client ID to be configured in
  /// `google-services.json` / the Google Cloud console. Returns
  /// [Failure] when the user cancels the consent sheet.
  Future<Result<AuthUser>> signInWithGoogle({
    bool confirmAccountSwitch = false,
  });
}
