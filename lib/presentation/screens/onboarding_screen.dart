import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../providers/auth_providers.dart';
import '../providers/onboarding_providers.dart';
import '../widgets/auth_sheet.dart';

/// A single onboarding carousel slide.
class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
}

const _slides = [
  _OnboardingSlide(
    icon: Icons.qr_code_scanner_rounded,
    title: 'Scan any barcode',
    subtitle:
        'Point the camera at any packaged product and pull up its complete '
        'profile in seconds.',
    gradient: [AppColors.primaryDark, AppColors.primary],
  ),
  _OnboardingSlide(
    icon: Icons.analytics_rounded,
    title: 'Understand what’s inside',
    subtitle:
        'Get a clear health score, nutrition facts and an ingredient '
        'breakdown — no label decoding needed.',
    gradient: [AppColors.primary, AppColors.primaryLight],
  ),
  _OnboardingSlide(
    icon: Icons.verified_rounded,
    title: 'Make informed choices',
    subtitle:
        'Spot hidden sugars, salt and additives before you buy, and build a '
        'healthier pantry one scan at a time.',
    gradient: [AppColors.primaryLight, AppColors.accent],
  ),
];

/// Onboarding flow: feature carousel + authentication (guest / Google / email).
///
/// Authentication is required to enter the app. "Skip intro" advances to the
/// guest and account choices without bypassing authentication.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _authenticate(Future<bool> Function() action) async {
    final succeeded = await action();
    if (!mounted) return;
    if (succeeded) {
      context.go(AppRoutes.home);
    }
  }

  bool _hasGuestAccount() {
    final user = ref.read(currentUserProvider);
    return user?.isAnonymous == true;
  }

  Future<void> _openEmailAuth({
    required bool initialIsSignUp,
    required OnboardingController controller,
  }) {
    final confirmAccountSwitch = _hasGuestAccount();
    return showEmailAuthSheet(
      context,
      initialIsSignUp: initialIsSignUp,
      onSubmit: (email, password, {isSignUp = false}) => controller.submitEmail(
        email,
        password,
        isSignUp: isSignUp,
        confirmAccountSwitch: confirmAccountSwitch,
      ),
    );
  }

  void _skipIntro() {
    _pageController.animateToPage(
      OnboardingController.totalPages - 1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _continueWithExistingAccount() {
    ref
        .read(onboardingControllerProvider.notifier)
        .continueWithExistingAccount();
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final currentUser = ref.watch(currentUserProvider);
    final isLastPage = state.page == OnboardingController.totalPages - 1;
    final hasAuthenticatedAccount =
        currentUser != null && !currentUser.isAnonymous;

    return Scaffold(
      body: Stack(
        children: [
          // Brand gradient background.
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _slides[state.page].gradient,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: isLastPage
                        ? const SizedBox(height: 48)
                        : TextButton(
                            onPressed: state.busy == AuthBusyAction.none
                                ? _skipIntro
                                : null,
                            child: const Text(
                              'Skip intro',
                              style: TextStyle(color: Colors.white70),
                            ),
                      ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: controller.setPage,
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusXl,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Icon(
                                slide.icon,
                                size: 64,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w400,
                                  ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                _DotsIndicator(currentPage: state.page, total: _slides.length),
                const SizedBox(height: AppSpacing.md),
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Text(
                      state.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFFD3D3),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                _BottomActions(
                  isLastPage: isLastPage,
                  busy: state.busy,
                  hasAuthenticatedAccount: hasAuthenticatedAccount,
                  accountLabel: currentUser?.displayName ?? currentUser?.email,
                  onNext: () {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                  onContinue: _continueWithExistingAccount,
                  onGuest: () => _authenticate(controller.continueAsGuest),
                  onGoogle: () async {
                    final confirmAccountSwitch = _hasGuestAccount();
                    await _authenticate(
                      () => controller.signInWithGoogle(
                        confirmAccountSwitch: confirmAccountSwitch,
                      ),
                    );
                  },
                  onSignOut: () => controller.signOut(),
                  onEmailSignIn: () => _openEmailAuth(
                    initialIsSignUp: false,
                    controller: controller,
                  ),
                  onEmailSignUp: () => _openEmailAuth(
                    initialIsSignUp: true,
                    controller: controller,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DotsIndicator extends StatelessWidget {
  const _DotsIndicator({required this.currentPage, required this.total});

  final int currentPage;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (index) {
        final active = index == currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          ),
        );
      }),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.isLastPage,
    required this.busy,
    required this.hasAuthenticatedAccount,
    required this.accountLabel,
    required this.onNext,
    required this.onContinue,
    required this.onGuest,
    required this.onGoogle,
    required this.onSignOut,
    required this.onEmailSignIn,
    required this.onEmailSignUp,
  });

  final bool isLastPage;
  final AuthBusyAction busy;
  final bool hasAuthenticatedAccount;
  final String? accountLabel;
  final VoidCallback onNext;
  final VoidCallback onContinue;
  final VoidCallback onGuest;
  final VoidCallback onGoogle;
  final VoidCallback onSignOut;
  final VoidCallback onEmailSignIn;
  final VoidCallback onEmailSignUp;

  @override
  Widget build(BuildContext context) {
    final working = busy != AuthBusyAction.none;

    if (!isLastPage) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: working ? null : onNext,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                ),
                child: const Text('Next'),
              ),
            ),
          ],
        ),
      );
    }

    if (hasAuthenticatedAccount) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              accountLabel == null
                  ? 'You are already signed in.'
                  : 'Signed in as $accountLabel',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: working ? null : onContinue,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                ),
                icon: const Icon(Icons.account_circle_outlined),
                label: const Text('Continue with existing account'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: working ? null : onSignOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                icon: busy == AuthBusyAction.signOut
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: busy == AuthBusyAction.guest ? null : onGuest,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
              ),
              icon: busy == AuthBusyAction.guest
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryDark,
                      ),
                    )
                  : const Icon(Icons.person_outline_rounded),
              label: const Text('Continue as guest'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: busy == AuthBusyAction.google ? null : onGoogle,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
              ),
              icon: busy == AuthBusyAction.google
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.g_mobiledata_rounded),
              label: const Text('Continue with Google'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Existing account history stays separate.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: working ? null : onEmailSignIn,
                  child: const Text(
                    'Sign in with email',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              Expanded(
                child: TextButton(
                  onPressed: working ? null : onEmailSignUp,
                  child: const Text(
                    'Create account',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
