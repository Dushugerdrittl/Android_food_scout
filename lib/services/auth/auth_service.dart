import 'package:firebase_auth/firebase_auth.dart';

/// Provides access to the current user's UID (authenticated or guest).
/// Used by services that need to distinguish between authenticated and guest users.
abstract class AuthService {
  /// Gets the current user's UID.
  /// Returns null if no user is logged in or guest initialized.
  String? get currentUID;

  /// Returns true if the current user is authenticated (not guest).
  bool get isAuthenticated;

  /// Gets the Firebase User object directly.
  User? get firebaseUser;
}

/// Concrete implementation wrapping FirebaseAuth.
class FirebaseAuthServiceAdapter implements AuthService {
  FirebaseAuthServiceAdapter({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  String? get currentUID => _auth.currentUser?.uid;

  @override
  bool get isAuthenticated => _auth.currentUser != null;

  @override
  User? get firebaseUser => _auth.currentUser;
}
