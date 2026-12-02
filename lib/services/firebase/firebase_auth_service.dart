import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/constants/hive_boxes.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/authentication_service.dart';
import '../../services/cache/offline_cache_database.dart';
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
    OfflineCacheDatabase? database,
  }) : _authInstance = auth,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _database = database ?? OfflineCacheDatabase.instance;

  final FirebaseAuth? _authInstance;
  final GoogleSignIn _googleSignIn;
  final OfflineCacheDatabase _database;

  FirebaseAuth get _auth => _authInstance ?? FirebaseAuth.instance;

  bool _googleInitialized = false;
  Future<Result<AuthUser>>? _anonymousSignInInFlight;

  // ── Auth-state stream ────────────────────────────────────────────────

  /// Broadcasts the current user as a pure-Dart [AuthUser] (or `null`).
  /// Mirrors [FirebaseAuth.idTokenChanges] semantics: fires on sign-in,
  /// sign-out, token refresh, and profile changes. Also emits the local
  /// guest if no Firebase user is signed in but a local guest exists.
  /// Respects the `guest_mode` flag: when true, treats the Firebase user
  /// as a guest (keeps UID but shows as anonymous).
  @override
  Stream<AuthUser?> get authStateChanges {
    try {
      return _auth.idTokenChanges().asyncMap(_mapFirebaseOrLocal);
    } on Object catch (error, stackTrace) {
      return Stream<AuthUser?>.error(error, stackTrace);
    }
  }

  @override
  AuthUser? get currentUser {
    User? firebaseUser;
    try {
      firebaseUser = _auth.currentUser;
    } on Object catch (error) {
      debugPrint('Firebase Auth is unavailable: $error');
    }
    if (firebaseUser != null) {
      // Check guest_mode flag — if set, present as guest but keep UID.
      try {
        final db = _database;
        if (db.isInitialized && db.settings.get('guest_mode') == true) {
          return AuthUser(
            uid: firebaseUser.uid,
            provider: AuthProvider.anonymous,
            displayName: 'Guest',
            email: firebaseUser.email,
            photoUrl: firebaseUser.photoURL,
            hasCloudIdentity: true,
          );
        }
      } catch (_) {}
      return _mapUser(firebaseUser);
    }
    // Synchronous fallback for local guest (Hive is synchronous for reads).
    try {
      final db = _database;
      if (!db.isInitialized) return null;
      final uid = db.settings.get('local_guest_uid') as String?;
      if (uid == null) return null;
      return AuthUser(
        uid: uid,
        provider: AuthProvider.anonymous,
        displayName: 'Guest',
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isSignedIn {
    User? firebaseUser;
    try {
      firebaseUser = _auth.currentUser;
    } on Object catch (error) {
      debugPrint('Firebase Auth is unavailable: $error');
    }
    if (firebaseUser != null) return true;
    return _hasLocalGuest();
  }

  /// Maps a Firebase [User] to [AuthUser], or falls back to local guest.
  /// Respects the `guest_mode` flag.
  Future<AuthUser?> _mapFirebaseOrLocal(User? firebaseUser) async {
    if (firebaseUser != null) {
      // Check guest_mode flag asynchronously.
      try {
        final db = _database;
        if (db.isInitialized && await _isGuestMode()) {
          return AuthUser(
            uid: firebaseUser.uid,
            provider: AuthProvider.anonymous,
            displayName: 'Guest',
            email: firebaseUser.email,
            photoUrl: firebaseUser.photoURL,
            hasCloudIdentity: true,
          );
        }
      } catch (_) {}
      return _mapUser(firebaseUser);
    }
    return _getLocalGuest();
  }

  /// Checks if guest_mode flag is set.
  Future<bool> _isGuestMode() async {
    try {
      final db = _database;
      if (!db.isInitialized) return false;
      return db.settings.get('guest_mode') == true;
    } catch (_) {
      return false;
    }
  }

  /// Returns the persisted local guest, or `null` if none exists.
  Future<AuthUser?> _getLocalGuest() async {
    try {
      final db = _database;
      if (!db.isInitialized) return null;
      final uid = db.settings.get('local_guest_uid') as String?;
      if (uid == null) return null;
      return AuthUser(
        uid: uid,
        provider: AuthProvider.anonymous,
        displayName: 'Guest',
      );
    } catch (_) {
      return null;
    }
  }

  /// Checks if a local guest UID exists in settings.
  bool _hasLocalGuest() {
    try {
      final db = _database;
      if (!db.isInitialized) return false;
      return db.settings.get('local_guest_uid') != null;
    } catch (_) {
      return false;
    }
  }

  String? _localGuestUid() {
    final db = _database;
    if (!db.isInitialized) return null;
    return db.settings.get('local_guest_uid') as String?;
  }

  // ── Anonymous authentication ────────────────────────────────────────

  @override
  Future<Result<AuthUser>> signInAnonymously() {
    final inFlight = _anonymousSignInInFlight;
    if (inFlight != null) return inFlight;

    User? currentUser;
    try {
      currentUser = _auth.currentUser;
    } on Object catch (error) {
      debugPrint('Firebase Auth is unavailable for guest sign-in: $error');
    }
    if (currentUser != null) {
      if (currentUser.isAnonymous) {
        return _markExistingGuestSession(currentUser);
      }
      return Future.value(
        Failure(
          AuthFailure(
            'An account is already signed in. Sign out before continuing as a guest.',
          ),
        ),
      );
    }

    late final Future<Result<AuthUser>> attempt;
    attempt = _signInAnonymously().whenComplete(() {
      if (identical(_anonymousSignInInFlight, attempt)) {
        _anonymousSignInInFlight = null;
      }
    });
    _anonymousSignInInFlight = attempt;
    return attempt;
  }

  Future<Result<AuthUser>> _signInAnonymously() async {
    final UserCredential credentials;
    try {
      credentials = await _auth.signInAnonymously();
    } on FirebaseAuthException catch (e) {
      // If anonymous auth is disabled or Firebase isn't configured, fall back
      // to a local-only guest because the user explicitly chose guest mode.
      debugPrint(
        'Anonymous sign-in FirebaseAuthException code=${e.code} message=${e.message}; falling back to local guest.',
      );
      return _createLocalGuest();
    } catch (e) {
      debugPrint(
        'Anonymous sign-in unknown error: $e; falling back to local guest.',
      );
      return _createLocalGuest();
    }

    try {
      await _clearGuestSessionMarkers();
      await _markGuestSessionExplicit();
      return Success(_mapUser(credentials.user!));
    } on Object catch (error) {
      return Failure(
        AuthFailure('Could not save guest access choice: $error'),
      );
    }
  }

  Future<Result<AuthUser>> _markExistingGuestSession(User user) async {
    try {
      await _markGuestSessionExplicit();
      return Success(_mapUser(user));
    } on Object catch (error) {
      return Failure(AuthFailure('Could not save guest access choice: $error'));
    }
  }

  Future<void> _markGuestSessionExplicit() async {
    final db = _database;
    if (!db.isInitialized) {
      throw StateError('Local storage is not ready.');
    }
    await db.settings.put(SettingsKeys.explicitGuestSession, true);
  }

  /// Clears persisted guest-mode state when an account is linked or signed out.
  Future<void> _clearGuestSessionMarkers() async {
    final db = _database;
    if (!db.isInitialized) return;
    await db.settings.delete('guest_mode');
    await db.settings.delete(SettingsKeys.explicitGuestSession);
  }

  /// Creates a purely local anonymous [AuthUser] persisted in Hive.
  ///
  /// Used when Firebase is unavailable (no config / offline / disabled).
  /// The UID is stable per-device so the same guest identity survives app
  /// restarts.
  Future<Result<AuthUser>> _createLocalGuest() async {
    try {
      final db = _database;
      if (!db.isInitialized) {
        // Hive not ready yet — this should not happen in normal flow because
        // splash initializes it first, but guard anyway.
        return Failure(AuthFailure('Local storage not ready'));
      }

      // Retrieve or generate a stable guest UID for this device.
      const key = 'local_guest_uid';
      String? uid = db.settings.get(key) as String?;
      if (uid == null) {
        uid = _generateLocalUid();
        await db.settings.put(key, uid);
      }
      await _markGuestSessionExplicit();

      final user = AuthUser(
        uid: uid,
        provider: AuthProvider.anonymous,
        displayName: 'Guest',
      );
      return Success(user);
    } catch (e) {
      return Failure(AuthFailure('Could not create local guest: $e'));
    }
  }

  /// Generates a reasonably unique local UID (20-char base36).
  String _generateLocalUid() =>
      Random().nextInt(1 << 30).toRadixString(36).padLeft(20, '0');

  // ── Email/password architecture (service ready, UI in Phase 3) ───────

  @override
  Future<Result<AuthUser>> signInWithEmail(
    String email,
    String password, {
    bool confirmAccountSwitch = false,
  }) async {
    try {
      final currentFirebaseUser = _auth.currentUser;
      final hasGuestSession =
          currentFirebaseUser?.isAnonymous == true ||
          (currentFirebaseUser == null && _localGuestUid() != null);
      if (hasGuestSession && !confirmAccountSwitch) {
        return const Failure(
          AuthFailure(
            'Confirm the account switch before signing in. Guest scans stay '
            'separate from the account you choose.',
          ),
        );
      }

      final credentials = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _clearGuestSessionMarkers();
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'Email sign-in FirebaseAuthException code=${e.code} message=${e.message}',
      );
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Email sign-in unknown error: $e');
      return Failure(AuthFailure('Email sign-in failed: $e'));
    }
  }

  @override
  Future<Result<AuthUser>> signUpWithEmail(
    String email,
    String password, {
    bool confirmAccountSwitch = false,
  }) async {
    try {
      final emailCredential = EmailAuthProvider.credential(
        email: email.trim(),
        password: password,
      );
      final currentFirebaseUser = _auth.currentUser;

      if (currentFirebaseUser != null && currentFirebaseUser.isAnonymous) {
        try {
          final userCredentials = await currentFirebaseUser.linkWithCredential(
            emailCredential,
          );
          await _clearGuestSessionMarkers();
          return Success(_mapUser(userCredentials.user!));
        } on FirebaseAuthException catch (e) {
          if (e.code == 'credential-already-in-use' ||
              e.code == 'email-already-in-use') {
            return const Failure(
              AuthFailure(
                'This email already has an account. Choose “Sign in” to '
                'continue; guest scans stay separate from that account.',
              ),
            );
          }
          debugPrint(
            'Email sign-up FirebaseAuthException code=${e.code} message=${e.message}',
          );
          return Failure(AuthFailure(_authErrorMessage(e)));
        }
      }

      if (currentFirebaseUser == null && _localGuestUid() != null) {
        if (!confirmAccountSwitch) {
          return const Failure(
            AuthFailure(
              'Confirm that you want to create an account. Existing guest '
              'scans will remain separate.',
            ),
          );
        }
      }

      final credentials = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _clearGuestSessionMarkers();
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'Email sign-up FirebaseAuthException code=${e.code} message=${e.message}',
      );
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        return const Failure(
          AuthFailure(
            'This email already has an account. Choose “Sign in” to continue; '
            'guest scans stay separate from that account.',
          ),
        );
      }
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Email sign-up unknown error: $e');
      return Failure(AuthFailure('Email sign-up failed: $e'));
    }
  }

  // ── Google sign-in architecture (service ready, UI in Phase 3) ───────

  /// google_sign_in 7.x requires an explicit, awaited [GoogleSignIn.initialize]
  /// before any other method is used — only then does the Android platform
  /// resolve `serverClientId` (from the `default_web_client_id` resource that
  /// the google-services Gradle plugin generates from `google-services.json`).
  /// Without it the native getCredential call fails with
  /// MISSING_SERVER_CLIENT_ID ("serverClientId must be provided on Android").
  ///
  /// Idempotent: the docs forbid calling initialize() more than once.
  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize();
    _googleInitialized = true;
  }

  @override
  Future<Result<AuthUser>> signInWithGoogle({
    bool confirmAccountSwitch = false,
  }) async {
    try {
      await _ensureGoogleInitialized();

      // google_sign_in 7.x: authenticate() throws on failure/cancel.
      final googleUser = await _googleSignIn.authenticate();
      final credential = GoogleAuthProvider.credential(
        // v7 exposes only the idToken here.
        idToken: googleUser.authentication.idToken,
      );

      final currentFirebaseUser = _auth.currentUser;
      if (currentFirebaseUser != null && currentFirebaseUser.isAnonymous) {
        try {
          final userCredentials = await currentFirebaseUser.linkWithCredential(
            credential,
          );
          await _clearGuestSessionMarkers();
          return Success(_mapUser(userCredentials.user!));
        } on FirebaseAuthException catch (e) {
          if (e.code == 'credential-already-in-use') {
            if (!confirmAccountSwitch) {
              return const Failure(
                AuthFailure(
                  'This Google account already exists. Confirm the account '
                  'switch before continuing. Guest scans stay separate.',
                ),
              );
            }
            final userCredentials = await _auth.signInWithCredential(
              credential,
            );
            await _clearGuestSessionMarkers();
            return Success(_mapUser(userCredentials.user!));
          }
          debugPrint(
            'FirebaseAuthException code=${e.code} message=${e.message}',
          );
          return Failure(AuthFailure(_authErrorMessage(e)));
        }
      }

      final hasLocalGuest =
          currentFirebaseUser == null && _localGuestUid() != null;
      if (hasLocalGuest && !confirmAccountSwitch) {
        return const Failure(
          AuthFailure(
            'Confirm the account switch before signing in. Guest scans stay '
            'separate from the account you choose.',
          ),
        );
      }

      final userCredentials = await _auth.signInWithCredential(credential);
      await _clearGuestSessionMarkers();
      return Success(_mapUser(userCredentials.user!));
    } on GoogleSignInException catch (e) {
      debugPrint(
        'GoogleSignInException code=${e.code} description=${e.description}',
      );
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const Failure(AuthFailure('Google sign-in cancelled'));
      }
      return Failure(AuthFailure('Google sign-in failed: ${e.description}'));
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException code=${e.code} message=${e.message}');
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Google sign-in unknown error: $e');
      return Failure(AuthFailure('Google sign-in failed: $e'));
    }
  }

  // ── Sign-out / Switch to Guest ─────────────────────────────────────────

  @override
  Future<Result<void>> signOut() async {
    try {
      final db = _database;
      if (db.isInitialized) {
        await db.settings.delete('guest_mode');
        await db.settings.delete(SettingsKeys.explicitGuestSession);
      }

      // Sign out of Google first (if a Google session exists) to avoid
      // dangling OAuth tokens, then sign out of Firebase. Only initialize
      // Google when the current Firebase user is actually signed in via
      // Google — otherwise skip to avoid throwing on unconfigured clients.
      final currentFirebaseUser = _auth.currentUser;
      final isGoogleUser =
          currentFirebaseUser != null &&
          currentFirebaseUser.providerData.any(
            (p) => p.providerId == 'google.com',
          );
      if (isGoogleUser) {
        await _ensureGoogleInitialized();
        await _googleSignIn.signOut();
      }

      await _auth.signOut();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'Sign-out FirebaseAuthException code=${e.code} message=${e.message}',
      );
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Sign-out unknown error: $e');
      return Failure(AuthFailure('Sign-out failed: $e'));
    }
  }

  /// Signs out of Firebase and switches to an independent local-only guest.
  @override
  Future<Result<void>> switchToGuest() async {
    try {
      final currentFirebaseUser = _auth.currentUser;
      if (currentFirebaseUser?.isAnonymous == true ||
          (currentFirebaseUser == null && _localGuestUid() != null)) {
        return const Failure(AuthFailure('You are already using guest mode.'));
      }

      final db = _database;
      if (!db.isInitialized) {
        return Failure(AuthFailure('Local storage not ready'));
      }

      const localUidKey = 'local_guest_uid';
      final existingUid = db.settings.get(localUidKey) as String?;
      if (existingUid == null || existingUid.isEmpty) {
        await db.settings.put(localUidKey, _generateLocalUid());
      }
      await db.settings.put(SettingsKeys.explicitGuestSession, true);

      // Sign out of Google to clear OAuth tokens (if Google user).
      final isGoogleUser =
          currentFirebaseUser != null &&
          currentFirebaseUser.providerData.any(
            (p) => p.providerId == 'google.com',
          );
      if (isGoogleUser) {
        await _ensureGoogleInitialized();
        await _googleSignIn.signOut();
      }

      await db.settings.delete('guest_mode');
      await _auth.signOut();

      return const Success(null);
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'Switch to guest FirebaseAuthException code=${e.code} message=${e.message}',
      );
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Switch to guest unknown error: $e');
      return Failure(AuthFailure('Switch to guest failed: $e'));
    }
  }

  // ── Mapping helpers ──────────────────────────────────────────────────

  AuthUser _mapUser(User user) {
    final providerIds = user.providerData
        .map((info) => info.providerId)
        .toSet();

    return AuthUser(
      uid: user.uid,
      provider: _resolveProvider(providerIds, user.isAnonymous),
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isEmailVerified: user.emailVerified,
      createdAt: user.metadata.creationTime,
      hasCloudIdentity: true,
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
