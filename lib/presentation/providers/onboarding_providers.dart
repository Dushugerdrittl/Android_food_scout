import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/hive_boxes.dart';
import '../../core/utils/result.dart';
import '../../services/cache/offline_cache_database.dart';
import 'auth_providers.dart';

/// Which auth action is currently in flight on the onboarding screen.
enum AuthBusyAction { none, guest, google, email }

/// Immutable state for the onboarding flow.
class OnboardingState {
  const OnboardingState({
    required this.page,
    this.busy = AuthBusyAction.none,
    this.error,
  });

  /// Current onboarding carousel page (0-based).
  final int page;

  /// Auth action currently running, or [AuthBusyAction.none].
  final AuthBusyAction busy;

  /// Last auth error message, or `null`.
  final String? error;

  OnboardingState copyWith({int? page, AuthBusyAction? busy, String? error}) {
    return OnboardingState(
      page: page ?? this.page,
      busy: busy ?? this.busy,
      error: error ?? this.error,
    );
  }
}

/// Drives onboarding page navigation and authentication.
///
/// All auth calls go through [AuthenticationService] (vendor-wrapper rule):
/// sign-in failures surface as a single error message with retry, never a
/// crash. Firebase being unavailable is handled gracefully — the user stays
/// on the onboarding screen with an explanatory message.
class OnboardingController extends Notifier<OnboardingState> {
  /// Total number of onboarding carousel pages.
  static const int totalPages = 3;

  @override
  OnboardingState build() => const OnboardingState(page: 0);

  void nextPage() {
    final page = (state.page + 1).clamp(0, totalPages - 1);
    state = state.copyWith(page: page);
  }

  void setPage(int page) {
    state = state.copyWith(page: page.clamp(0, totalPages - 1));
  }

  /// Continues as a guest (anonymous Firebase session).
  Future<bool> continueAsGuest() => _authenticate(
        AuthBusyAction.guest,
        () => ref.read(authenticationServiceProvider).signInAnonymously(),
      );

  /// Signs in with Google OAuth.
  Future<bool> signInWithGoogle() => _authenticate(
        AuthBusyAction.google,
        () => ref.read(authenticationServiceProvider).signInWithGoogle(),
      );

  /// Signs in (or creates an account) with email + password.
  Future<bool> submitEmail(
    String email,
    String password, {
    required bool isSignUp,
  }) {
    return _authenticate(AuthBusyAction.email, () {
      final service = ref.read(authenticationServiceProvider);
      return isSignUp
          ? service.signUpWithEmail(email, password)
          : service.signInWithEmail(email, password);
    });
  }

  Future<bool> _authenticate(
    AuthBusyAction action,
    Future<Result<Object>> Function() operation,
  ) async {
    state = state.copyWith(busy: action, error: null);
    try {
      final result = await operation();
      return switch (result) {
        Success() => _markOnboardingComplete(),
        Failure() => _handleFailure(result as Failure),
      };
    } catch (_) {
      // Firebase Core may not have bootstrapped (no google-services / offline).
      state = state.copyWith(
        busy: AuthBusyAction.none,
        error: 'Sign-in is unavailable right now. Try again in a moment.',
      );
      return false;
    }
  }

  /// Persists that onboarding has been completed so the splash screen skips
  /// this flow on next launch. Best-effort: a persistence failure must not
  /// block the user from entering the app, so we always return `true`.
  bool _markOnboardingComplete() {
    final db = OfflineCacheDatabase.instance;
    if (db.isInitialized) {
      db.settings.put(SettingsKeys.onboardingCompleted, true);
    }
    return true;
  }

  /// Completes onboarding without authenticating (the "Skip" action).
  ///
  /// Saves the completion flag and returns `true` so callers navigate into the
  /// app shell immediately.
  bool skipOnboarding() => _markOnboardingComplete();

  bool _handleFailure(Failure failure) {
    state = state.copyWith(busy: AuthBusyAction.none, error: failure.error.message);
    return false;
  }
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
  OnboardingController.new,
);
