import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/history_screen.dart';
import '../../presentation/screens/home_screen.dart';
import '../../presentation/screens/manual_entry_screen.dart';
import '../../presentation/screens/onboarding_screen.dart';
import '../../presentation/screens/product_detail_screen.dart';
import '../../presentation/screens/profile_screen.dart';
import '../../presentation/screens/scanner_screen.dart';
import '../../presentation/screens/search_screen.dart';
import '../../presentation/screens/shell_screen.dart';
import '../../presentation/screens/splash_screen.dart';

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
  static const String manualEntry = '/manual-entry';
  static const String search = '/search';

  /// Builds a product-detail path for [barcode].
  static String productOf(String barcode) => '/product/$barcode';
}

/// The app's GoRouter configuration.
///
/// Flow: splash (bootstrap) → onboarding (auth) → shell (bottom navigation)
/// with the four primary destinations, plus pushable routes for product
/// detail, search and manual entry.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.manualEntry,
        builder: (context, state) => const ManualEntryScreen(),
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (context, state) => ProductDetailScreen(
          barcode: state.pathParameters['barcode']!,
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
