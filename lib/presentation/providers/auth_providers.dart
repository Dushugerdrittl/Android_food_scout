import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/authentication_service.dart';
import '../../services/firebase/firebase_auth_service.dart';

/// Provides the [AuthenticationService] implementation.
///
/// Override in tests with a mock (mocktail) or a fake service. Presentation
/// code reads this provider and never imports `firebase_auth` directly.
final authenticationServiceProvider = Provider<AuthenticationService>(
  (ref) => FirebaseAuthService(),
);

/// Streams the current [AuthUser] (or `null` when signed out).
///
/// Use with `ref.watch(authStateProvider)` to rebuild widgets on
/// sign-in/sign-out. Starts with the current user then follows
/// [AuthenticationService.authStateChanges].
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) {
    final service = ref.watch(authenticationServiceProvider);
    return service.authStateChanges;
  },
);

/// Snapshot convenience: the currently signed-in user, or `null`.
///
/// Useful for one-off reads (e.g. attaching a UID to analytics events)
/// without subscribing to the stream.
final currentUserProvider = Provider<AuthUser?>(
  (ref) => ref.watch(authenticationServiceProvider).currentUser,
);

/// Whether a signed-in user exists right now.
final isSignedInProvider = Provider<bool>(
  (ref) => ref.watch(authenticationServiceProvider).isSignedIn,
);