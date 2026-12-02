import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/hive_boxes.dart';
import '../../services/cache/offline_cache_database.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../providers/auth_providers.dart';
import '../providers/splash_provider.dart';

/// Launch splash: brand moment + app bootstrap.
///
/// Shows the Scout Analysis brand while the injected bootstrap runs
/// ([splashBootstrapProvider] — Hive init + minimum brand hold), then hands
/// off to the next route. Bootstrap failures are non-fatal: the app always
/// proceeds.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  bool _motionPreferenceApplied = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _fade = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_motionPreferenceApplied) {
      _controller.forward();
    }
    _motionPreferenceApplied = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Restores the app only for an account or an explicitly chosen guest.
  ///
  /// On first launch (or when persistence is unavailable) the user sees the
  /// onboarding carousel + authentication. On subsequent launches the
  /// `onboarding_completed` flag (persisted in the Hive settings box) sends
  /// them straight into the app shell on the tab they last viewed.
  void _navigateAfterBootstrap() {
    final db = OfflineCacheDatabase.instance;
    final user = ref.read(authenticationServiceProvider).currentUser;
    final explicitGuest =
        db.isInitialized &&
        db.settings.get(SettingsKeys.explicitGuestSession) == true;
    final hasAuthorizedSession =
        user != null && (!user.isAnonymous || explicitGuest);
    final completed = db.isInitialized &&
        db.settings.get(SettingsKeys.onboardingCompleted) == true;
    if (!hasAuthorizedSession || !completed) {
      context.go(AppRoutes.onboarding);
      return;
    }

    // Reopen on the bottom-nav tab the user last viewed (defaults to Home).
    final savedTab = db.settings.get(SettingsKeys.lastTabIndex);
    final route = (savedTab is int && savedTab >= 0 && savedTab < 4)
        ? switch (savedTab) {
            1 => AppRoutes.scan,
            2 => AppRoutes.history,
            3 => AppRoutes.profile,
            _ => AppRoutes.home,
          }
        : AppRoutes.home;
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    // Advance when bootstrap reaches a terminal phase (success or failure).
    ref.listen<SplashPhase>(splashControllerProvider, (previous, next) {
      if (next == SplashPhase.done || next == SplashPhase.failed) {
        if (mounted) _navigateAfterBootstrap();
      }
    });

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryDark,
              AppColors.background,
              AppColors.primary,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              children: [
                const Spacer(),
                FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: const _BrandBlock(),
                  ),
                ),
                const Spacer(),
                const _BootstrapStatus(),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          child: const Icon(
            Icons.qr_code_scanner_rounded,
            size: 52,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          AppStrings.appName,
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          AppStrings.tagline,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}

class _BootstrapStatus extends StatelessWidget {
  const _BootstrapStatus();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white70,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          AppStrings.preparing,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
        ),
      ],
    );
  }
}
