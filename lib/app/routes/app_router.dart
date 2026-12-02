import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/hive_boxes.dart';
import '../../core/deep_links/deep_link_handler.dart';
import '../../domain/entities/auth_user.dart';
import '../../services/cache/offline_cache_database.dart';
import '../../presentation/screens/history_screen.dart';
import '../../presentation/screens/home_screen.dart';
import '../../presentation/screens/ingredient_capture_screen.dart';
import '../../presentation/screens/licenses_screen.dart';
import '../../presentation/screens/manual_entry_screen.dart';
import '../../presentation/screens/onboarding_screen.dart';
import '../../presentation/screens/product_comparison_screen.dart';
import '../../presentation/screens/product_detail_screen.dart';
import '../../presentation/screens/profile_screen.dart';
import '../../presentation/screens/scanner_screen.dart';
import '../../presentation/screens/search_screen.dart';
import '../../presentation/screens/shell_screen.dart';
import '../../presentation/screens/splash_screen.dart';
import '../../presentation/providers/auth_providers.dart';
import '../../presentation/widgets/error_boundary.dart';

/// Custom page transitions for smoother navigation.
CustomTransitionPage _buildPage({
  required Widget child,
  required String key,
  TransitionType type = TransitionType.fade,
}) {
  return CustomTransitionPage(
    key: ValueKey(key),
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      switch (type) {
        case TransitionType.fade:
          return FadeTransition(opacity: animation, child: child);
        case TransitionType.slideUp:
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0, 0.1),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: FadeTransition(opacity: animation, child: child),
          );
        case TransitionType.slideRight:
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(1.0, 0.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          );
      }
    },
  );
}

enum TransitionType { fade, slideUp, slideRight }

/// Central route-path registry (ADR-03 — GoRouter).
abstract final class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String shell = '/shell';
  static const String home = '/shell/home';
  static const String scan = '/shell/scan';
  static const String history = '/shell/history';
  static const String profile = '/shell/profile';
  static const String productDetail = '/product/:barcode';
  static const String productComparison = '/compare/:barcodeA/:barcodeB';
  static const String manualEntry = '/manual-entry';
  static const String search = '/search';
  static const String ingredientCapture = '/ingredient-capture/:barcode';
  static const String licenses = '/licenses';

  /// Builds a product-detail path for [barcode].
  static String productOf(String barcode) => '/product/$barcode';

  /// Builds a product-comparison path for [barcodeA] vs [barcodeB].
  static String compareProducts(String barcodeA, String barcodeB) =>
      '/compare/$barcodeA/$barcodeB';

  /// Builds an ingredient-capture path for [barcode] with optional [productName].
  static String ingredientCaptureOf(String barcode, {String? productName}) {
    final queryParams = <String, String>{};
    if (productName != null) queryParams['name'] = productName;
    final uri = Uri(
      path: '/ingredient-capture/$barcode',
      queryParameters: queryParams,
    );
    return uri.toString();
  }
}

/// The app's GoRouter configuration.
///
/// Flow: splash (bootstrap) → onboarding (auth) → shell (bottom navigation)
/// with the four primary destinations, plus pushable routes for product
/// detail, search and manual entry. The initial location is always the splash
/// route; the splash screen then routes to the persisted tab (or onboarding)
/// once Hive is ready.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authService = ref.watch(authenticationServiceProvider);
  final authRefresh = _AuthRouterRefresh(authService.authStateChanges);
  ref.onDispose(authRefresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final mapped = DeepLinkHandler.parse(state.uri);
      final destination = mapped ?? state.uri.path;
      final isPublicRoute =
          destination == AppRoutes.splash ||
          destination == AppRoutes.onboarding ||
          destination == AppRoutes.licenses;
      final db = OfflineCacheDatabase.instance;
      final explicitGuest =
          db.isInitialized &&
          db.settings.get(SettingsKeys.explicitGuestSession) == true;
      final user = authService.currentUser;
      final authorized = user != null && (!user.isAnonymous || explicitGuest);

      if (!authorized && !isPublicRoute) return AppRoutes.onboarding;
      if (authorized && destination == AppRoutes.onboarding) {
        return AppRoutes.home;
      }
      if (mapped != null && mapped != state.uri.path) return mapped;
      return null;
    },
    errorBuilder: (context, state) => ErrorFallbackScreen(
      message: state.error?.toString(),
      onRetry: () => context.go(AppRoutes.home),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) => _buildPage(
          child: const SplashScreen(),
          key: AppRoutes.splash,
          type: TransitionType.fade,
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) => _buildPage(
          child: const OnboardingScreen(),
          key: AppRoutes.onboarding,
          type: TransitionType.fade,
        ),
      ),
      GoRoute(
        path: AppRoutes.manualEntry,
        pageBuilder: (context, state) => _buildPage(
          child: const ManualEntryScreen(),
          key: AppRoutes.manualEntry,
          type: TransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: AppRoutes.search,
        pageBuilder: (context, state) => _buildPage(
          child: const SearchScreen(),
          key: AppRoutes.search,
          type: TransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: AppRoutes.licenses,
        pageBuilder: (context, state) => _buildPage(
          child: const LicensesScreen(),
          key: AppRoutes.licenses,
          type: TransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: AppRoutes.ingredientCapture,
        pageBuilder: (context, state) => _buildPage(
          child: IngredientCaptureScreen(
            barcode: state.pathParameters['barcode']!,
            initialProductName: state.uri.queryParameters['name'],
          ),
          key: AppRoutes.ingredientCapture,
          type: TransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        pageBuilder: (context, state) => _buildPage(
          child: ProductDetailScreen(barcode: state.pathParameters['barcode']!),
          key: AppRoutes.productDetail,
          type: TransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: AppRoutes.productComparison,
        pageBuilder: (context, state) => _buildPage(
          child: ProductComparisonRoute(
            barcodeA: state.pathParameters['barcodeA']!,
            barcodeB: state.pathParameters['barcodeB']!,
          ),
          key: AppRoutes.productComparison,
          type: TransitionType.slideRight,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.scan,
                builder: (context, state) => const ScannerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(Stream<AuthUser?> authChanges) {
    _subscription = authChanges.listen(
      (_) => notifyListeners(),
      onError: (Object _) => notifyListeners(),
    );
  }

  late final StreamSubscription<AuthUser?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
