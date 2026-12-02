import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/hive_boxes.dart';
import '../../core/utils/result.dart';
import '../../services/cache/offline_cache_database.dart';
import 'auth_providers.dart';

/// Which auth action is currently in flight on the onboarding screen.
enum AuthBusyAction { none, guest, google, email, signOut }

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

  OnboardingState copyWith({
    int? page,
    AuthBusyAction? busy,
    String? error,
    bool clearError = false,
  }) {
    return OnboardingState(
      page: page ?? this.page,
      busy: busy ?? this.busy,
      error: clearError ? null : error ?? this.error,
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
  Future<bool> signInWithGoogle({bool confirmAccountSwitch = false}) =>
      _authenticate(
        AuthBusyAction.google,
        () => ref
            .read(authenticationServiceProvider)
            .signInWithGoogle(confirmAccountSwitch: confirmAccountSwitch),
      );

  /// Signs in (or creates an account) with email + password.
  Future<bool> submitEmail(
    String email,
    String password, {
    required bool isSignUp,
    bool confirmAccountSwitch = false,
  }) {
    return _authenticate(AuthBusyAction.email, () {
      final service = ref.read(authenticationServiceProvider);
      return isSignUp
          ? service.signUpWithEmail(
              email,
              password,
              confirmAccountSwitch: confirmAccountSwitch,
            )
          : service.signInWithEmail(
              email,
              password,
              confirmAccountSwitch: confirmAccountSwitch,
            );
    });
  }

  /// Signs out without marking onboarding complete so the user can choose
  /// guest mode or another sign-in method.
  Future<bool> signOut() => _authenticate(
    AuthBusyAction.signOut,
    () => ref.read(authenticationServiceProvider).signOut(),
    completeOnSuccess: false,
  );

  Future<bool> _authenticate<T>(
    AuthBusyAction action,
    Future<Result<T>> Function() operation, {
    bool completeOnSuccess = true,
  }) async {
    state = state.copyWith(busy: action, clearError: true);
    try {
      final result = await operation();
      return switch (result) {
        Success() =>
          completeOnSuccess ? _markOnboardingComplete() : _finishSignOut(),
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

  bool _finishSignOut() {
    ref.invalidate(currentUserProvider);
    state = state.copyWith(busy: AuthBusyAction.none, clearError: true);
    return true;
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

  /// Continues into the app for an account that is already authenticated.
  bool continueWithExistingAccount() => _markOnboardingComplete();

  bool _handleFailure(Failure failure) {
    state = state.copyWith(
      busy: AuthBusyAction.none,
      error: failure.error.message,
    );
    return false;
  }
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );
