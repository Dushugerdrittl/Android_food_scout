import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/history_screen.dart';
import '../../presentation/screens/home_screen.dart';
import '../../presentation/screens/ingredient_capture_screen.dart';
import '../../presentation/screens/manual_entry_screen.dart';
import '../../presentation/screens/onboarding_screen.dart';
import '../../presentation/screens/product_comparison_screen.dart';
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
  static const String productComparison = '/compare/:barcodeA/:barcodeB';
  static const String manualEntry = '/manual-entry';
  static const String search = '/search';
  static const String ingredientCapture = '/ingredient-capture/:barcode';

  /// Builds a product-detail path for [barcode].
  static String productOf(String barcode) => '/product/$barcode';

  /// Builds a product-comparison path for [barcodeA] vs [barcodeB].
  static String compareProducts(String barcodeA, String barcodeB) =>
      '/compare/$barcodeA/$barcodeB';

  /// Builds an ingredient-capture path for [barcode] with optional [productName].
  static String ingredientCaptureOf(String barcode, {String? productName}) {
    final uri = Uri(path: '/ingredient-capture/$barcode', queryParameters: {
      'name': ?productName,
    });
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
        path: AppRoutes.ingredientCapture,
        builder: (context, state) => IngredientCaptureScreen(
          barcode: state.pathParameters['barcode']!,
          initialProductName: state.uri.queryParameters['name'],
        ),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (context, state) => ProductDetailScreen(
          barcode: state.pathParameters['barcode']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.productComparison,
        builder: (context, state) => ProductComparisonRoute(
          barcodeA: state.pathParameters['barcodeA']!,
          barcodeB: state.pathParameters['barcodeB']!,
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
