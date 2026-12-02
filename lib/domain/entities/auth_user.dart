import '../../shared/enums/auth_provider.dart';

/// Immutable domain entity describing the current authentication state.
///
/// Pure Dart — no `firebase_auth` import. The Firebase implementation maps
/// `User` → [AuthUser] so domain/UI code never depends on the vendor SDK.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.provider,
    this.email,
    this.displayName,
    this.photoUrl,
    this.isEmailVerified = false,
    this.createdAt,
    this.hasCloudIdentity = false,
  });

  /// Firebase Auth UID (stable across sessions).
  final String uid;

  /// Provider used to sign in (anonymous / email / google).
  final AuthProvider provider;

  /// Verified email (email/google flows).
  final String? email;

  /// Display name from the provider profile.
  final String? displayName;

  /// Profile photo URL (nullable for anonymous).
  final String? photoUrl;

  /// Whether the email has been verified (email flow only).
  final bool isEmailVerified;

  /// Account creation timestamp, when known.
  final DateTime? createdAt;

  /// Whether this session is backed by a Firebase Auth UID.
  ///
  /// Anonymous Firebase sessions remain cloud-backed even though
  /// [isAnonymous] is true; local-only guests do not.
  final bool hasCloudIdentity;

  /// True for guest sessions that can be upgraded to a real account.
  bool get isAnonymous => provider == AuthProvider.anonymous;
}