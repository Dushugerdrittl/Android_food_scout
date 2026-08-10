import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/authentication_service.dart';
import '../../shared/enums/auth_provider.dart';

/// Firebase-backed [AuthenticationService].
///
/// Lives in `services/firebase/` per ADR-15 (vendor wrappers isolate SDKs).
/// Feature/presentation code never imports `firebase_auth` — it receives
/// [AuthUser] through the domain [AuthenticationService] contract.
///
/// Every method returns [Result] instead of throwing; [FirebaseAuthException]s
/// and [GoogleSignInException]s are mapped to [AuthFailure] so the UI can
/// render a single error-retry pattern (ADR-14).
class FirebaseAuthService implements AuthenticationService {
  FirebaseAuthService({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  // ── Auth-state stream ────────────────────────────────────────────────

  /// Broadcasts the current user as a pure-Dart [AuthUser] (or `null`).
  /// Mirrors [FirebaseAuth.idTokenChanges] semantics: fires on sign-in,
  /// sign-out, token refresh, and profile changes.
  @override
  Stream<AuthUser?> get authStateChanges =>
      _auth.idTokenChanges().map(_mapUserOrNull);

  @override
  AuthUser? get currentUser => _mapUserOrNull(_auth.currentUser);

  @override
  bool get isSignedIn => _auth.currentUser != null;

  // ── Anonymous authentication ────────────────────────────────────────

  @override
  Future<Result<AuthUser>> signInAnonymously() async {
    try {
      final credentials = await _auth.signInAnonymously();
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      return Failure(AuthFailure('Anonymous sign-in failed: $e'));
    }
  }

  // ── Email/password architecture (service ready, UI in Phase 3) ───────

  @override
  Future<Result<AuthUser>> signInWithEmail(
    String email,
    String password,
  ) async {
    try {
      final credentials = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      return Failure(AuthFailure('Email sign-in failed: $e'));
    }
  }

  @override
  Future<Result<AuthUser>> signUpWithEmail(
    String email,
    String password,
  ) async {
    try {
      final credentials = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      return Failure(AuthFailure('Email sign-up failed: $e'));
    }
  }

  // ── Google sign-in architecture (service ready, UI in Phase 3) ───────

  @override
  Future<Result<AuthUser>> signInWithGoogle() async {
    try {
      // google_sign_in 7.x: authenticate() throws on failure/cancel — there
      // is no null-return "user cancelled" path.
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

      // v7 exposes only the idToken here (access tokens moved to the
      // authorization client) — the idToken is sufficient for Firebase.
      final credential = GoogleAuthProvider.credential(
        idToken: googleUser.authentication.idToken,
      );

      final userCredentials = await _auth.signInWithCredential(credential);
      return Success(_mapUser(userCredentials.user!));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const Failure(AuthFailure('Google sign-in cancelled'));
      }
      return Failure(AuthFailure('Google sign-in failed: ${e.description}'));
    } on FirebaseAuthException catch (e) {
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      return Failure(AuthFailure('Google sign-in failed: $e'));
    }
  }

  // ── Sign-out ─────────────────────────────────────────────────────────

  @override
  Future<Result<void>> signOut() async {
    try {
      // Sign out of Google first (if a Google session exists) to avoid
      // dangling OAuth tokens, then sign out of Firebase. Both calls are
      // safe when no session is active.
      await _googleSignIn.signOut();
      await _auth.signOut();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      return Failure(AuthFailure('Sign-out failed: $e'));
    }
  }

  // ── Mapping helpers ──────────────────────────────────────────────────

  AuthUser? _mapUserOrNull(User? user) => user == null ? null : _mapUser(user);

  AuthUser _mapUser(User user) {
    final providerIds = user.providerData.map((info) => info.providerId).toSet();

    return AuthUser(
      uid: user.uid,
      provider: _resolveProvider(providerIds, user.isAnonymous),
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isEmailVerified: user.emailVerified,
      createdAt: user.metadata.creationTime,
    );
  }

  AuthProvider _resolveProvider(Set<String> providerIds, bool isAnonymous) {
    if (isAnonymous || providerIds.isEmpty) return AuthProvider.anonymous;
    if (providerIds.contains('google.com')) return AuthProvider.google;
    if (providerIds.contains('password')) return AuthProvider.email;
    return AuthProvider.anonymous;
  }

  String _authErrorMessage(FirebaseAuthException e) {
    final message = switch (e.code) {
      'user-not-found' => 'No account found for this email.',
      'wrong-password' => 'Incorrect password.',
      'invalid-credential' => 'Invalid email or password.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Password is too weak.',
      'invalid-email' => 'The email address is not valid.',
      'user-disabled' => 'This account has been disabled.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'network-request-failed' => 'No internet connection.',
      'operation-not-allowed' => 'This sign-in method is not enabled.',
      _ => 'Authentication failed (${e.code}).',
    };
    return message;
  }
}