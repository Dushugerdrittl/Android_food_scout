import 'dart:async';
import 'dart:math';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';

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
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  bool _googleInitialized = false;

  // ── Auth-state stream ────────────────────────────────────────────────

  /// Broadcasts the current user as a pure-Dart [AuthUser] (or `null`).
  /// Mirrors [FirebaseAuth.idTokenChanges] semantics: fires on sign-in,
  /// sign-out, token refresh, and profile changes. Also emits the local
  /// guest if no Firebase user is signed in but a local guest exists.
  @override
  Stream<AuthUser?> get authStateChanges =>
      _auth.idTokenChanges().asyncMap(_mapFirebaseOrLocal);

  @override
  AuthUser? get currentUser {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser != null) return _mapUser(firebaseUser);
    // Synchronous fallback for local guest (Hive is synchronous for reads).
    try {
      final db = OfflineCacheDatabase.instance;
      if (!db.isInitialized) return null;
      final uid = db.settings.get('local_guest_uid') as String?;
      if (uid == null) return null;
      return AuthUser(uid: uid, provider: AuthProvider.anonymous, displayName: 'Guest');
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isSignedIn => _auth.currentUser != null || _hasLocalGuest();

  /// Maps a Firebase [User] to [AuthUser], or falls back to local guest.
  Future<AuthUser?> _mapFirebaseOrLocal(User? firebaseUser) async {
    if (firebaseUser != null) return _mapUser(firebaseUser);
    return _getLocalGuest();
  }

  /// Returns the persisted local guest, or `null` if none exists.
  Future<AuthUser?> _getLocalGuest() async {
    try {
      final db = OfflineCacheDatabase.instance;
      if (!db.isInitialized) return null;
      final uid = db.settings.get('local_guest_uid') as String?;
      if (uid == null) return null;
      return AuthUser(uid: uid, provider: AuthProvider.anonymous, displayName: 'Guest');
    } catch (_) {
      return null;
    }
  }

  /// Checks if a local guest UID exists in settings.
  bool _hasLocalGuest() {
    try {
      final db = OfflineCacheDatabase.instance;
      if (!db.isInitialized) return false;
      return db.settings.get('local_guest_uid') != null;
    } catch (_) {
      return false;
    }
  }

  // ── Anonymous authentication ────────────────────────────────────────

  @override
  Future<Result<AuthUser>> signInAnonymously() async {
    // Try Firebase first.
    try {
      final credentials = await _auth.signInAnonymously();
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      // If anonymous auth is disabled or Firebase isn't configured, fall back
      // to a local-only anonymous identity so the app remains usable offline.
      debugPrint('Anonymous sign-in FirebaseAuthException code=${e.code} message=${e.message}; falling back to local guest.');
      return _createLocalGuest();
    } catch (e) {
      debugPrint('Anonymous sign-in unknown error: $e; falling back to local guest.');
      return _createLocalGuest();
    }
  }

  /// Creates a purely local anonymous [AuthUser] persisted in Hive.
  ///
  /// Used when Firebase is unavailable (no config / offline / disabled).
  /// The UID is deterministic per-device so the same guest identity survives
  /// app restarts. Also registers the device in Firestore for tracking.
  Future<Result<AuthUser>> _createLocalGuest() async {
    try {
      final db = OfflineCacheDatabase.instance;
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

      // Register device in Firestore (best-effort, non-blocking)
      _registerGuestDevice(uid);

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

  /// Registers the guest device in Firestore for tracking.
  ///
  /// This is a fire-and-forget operation — failures are logged but don't
  /// block the guest sign-in flow. Uses server timestamps for firstSeen/lastSeen.
  Future<void> _registerGuestDevice(String deviceId) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final deviceInfo = await _getDeviceInfo();

      final docRef = FirebaseFirestore.instance.doc('guest_devices/$deviceId');
      
      // Check if document exists first
      final snapshot = await docRef.get();
      
      if (snapshot.exists) {
        // Update lastSeen only
        await docRef.update({'lastSeen': FieldValue.serverTimestamp()});
      } else {
        // Create new document with server timestamps
        await docRef.set({
          'firstSeen': FieldValue.serverTimestamp(),
          'lastSeen': FieldValue.serverTimestamp(),
          'appVersion': packageInfo.version,
          'platform': deviceInfo['platform'],
          'model': deviceInfo['model'],
        });
      }
    } catch (e) {
      debugPrint('Failed to register guest device in Firestore: $e');
      // Non-fatal — guest login continues without tracking
    }
  }

  /// Gets device platform and model info.
  Future<Map<String, String?>> _getDeviceInfo() async {
    try {
      final deviceInfoPlugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfoPlugin.androidInfo;
        return {
          'platform': 'android',
          'model': '${androidInfo.brand} ${androidInfo.model}',
        };
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfoPlugin.iosInfo;
        return {
          'platform': 'ios',
          'model': '${iosInfo.name} ${iosInfo.model}',
        };
      } else if (Platform.isWindows) {
        return {'platform': 'windows', 'model': 'Windows PC'};
      } else if (Platform.isMacOS) {
        return {'platform': 'macos', 'model': 'Mac'};
      } else if (Platform.isLinux) {
        return {'platform': 'linux', 'model': 'Linux'};
      }
    } catch (e) {
      debugPrint('Failed to get device info: $e');
    }
    return {'platform': null, 'model': null};
  }

  /// Generates a reasonably unique local UID (20-char base36).
  String _generateLocalUid() => Random().nextInt(1 << 30).toRadixString(36).padLeft(20, '0');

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
      debugPrint('Email sign-in FirebaseAuthException code=${e.code} message=${e.message}');
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Email sign-in unknown error: $e');
      return Failure(AuthFailure('Email sign-in failed: $e'));
    }
  }

  @override
  Future<Result<AuthUser>> signUpWithEmail(
    String email,
    String password,
  ) async {
    try {
      final emailCredential =
          EmailAuthProvider.credential(email: email.trim(), password: password);
      final currentFirebaseUser = _auth.currentUser;

      if (currentFirebaseUser != null && currentFirebaseUser.isAnonymous) {
        try {
          final userCredentials =
              await currentFirebaseUser.linkWithCredential(emailCredential);
          return Success(_mapUser(userCredentials.user!));
        } on FirebaseAuthException catch (e) {
          if (e.code == 'auth/credential-already-in-use') {
            return await signInWithEmail(email, password);
          }
          debugPrint(
              'Email sign-up FirebaseAuthException code=${e.code} message=${e.message}');
          return Failure(AuthFailure(_authErrorMessage(e)));
        }
      }

      final credentials = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return Success(_mapUser(credentials.user!));
    } on FirebaseAuthException catch (e) {
      debugPrint('Email sign-up FirebaseAuthException code=${e.code} message=${e.message}');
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
  Future<Result<AuthUser>> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();

      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: googleUser.authentication.idToken,
      );

      final currentFirebaseUser = _auth.currentUser;
      if (currentFirebaseUser != null && currentFirebaseUser.isAnonymous) {
        try {
          final userCredentials =
              await currentFirebaseUser.linkWithCredential(credential);
          return Success(_mapUser(userCredentials.user!));
        } on FirebaseAuthException catch (e) {
          if (e.code == 'auth/credential-already-in-use') {
            final userCredentials = await _auth.signInWithCredential(credential);
            return Success(_mapUser(userCredentials.user!));
          }
          debugPrint('FirebaseAuthException code=${e.code} message=${e.message}');
          return Failure(AuthFailure(_authErrorMessage(e)));
        }
      }

      final userCredentials = await _auth.signInWithCredential(credential);
      return Success(_mapUser(userCredentials.user!));
    } on GoogleSignInException catch (e) {
      debugPrint('GoogleSignInException code=${e.code} description=${e.description}');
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

  // ── Sign-out ─────────────────────────────────────────────────────────

  @override
  Future<Result<void>> signOut() async {
    try {
      // Clear local guest if present.
      final db = OfflineCacheDatabase.instance;
      if (db.isInitialized) {
        await db.settings.delete('local_guest_uid');
      }

      // Sign out of Google first (if a Google session exists) to avoid
      // dangling OAuth tokens, then sign out of Firebase. Both calls are
      // safe when no session is active.
      await _ensureGoogleInitialized();
      await _googleSignIn.signOut();
      await _auth.signOut();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      debugPrint('Sign-out FirebaseAuthException code=${e.code} message=${e.message}');
      return Failure(AuthFailure(_authErrorMessage(e)));
    } catch (e) {
      debugPrint('Sign-out unknown error: $e');
      return Failure(AuthFailure('Sign-out failed: $e'));
    }
  }

  // ── Mapping helpers ──────────────────────────────────────────────────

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