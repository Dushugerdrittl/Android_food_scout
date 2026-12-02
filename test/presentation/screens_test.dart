import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/domain/entities/auth_user.dart';
import 'package:scout_analysis/domain/repositories/authentication_service.dart';
import 'package:scout_analysis/models/health_score.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/presentation/providers/history_providers.dart';
import 'package:scout_analysis/presentation/providers/product_lookup_providers.dart';
import 'package:scout_analysis/presentation/providers/favorites_provider.dart';
import 'package:scout_analysis/presentation/providers/auth_providers.dart';
import 'package:scout_analysis/presentation/screens/history_screen.dart';
import 'package:scout_analysis/presentation/screens/manual_entry_screen.dart';
import 'package:scout_analysis/presentation/screens/onboarding_screen.dart';
import 'package:scout_analysis/presentation/screens/product_detail_screen.dart';
import 'package:scout_analysis/presentation/widgets/health_score_gauge.dart';
import 'package:scout_analysis/shared/enums/auth_provider.dart';

const _validEan = '8901058202540';

class _MockAuthenticationService extends Mock
    implements AuthenticationService {}

final _product = Product(
  barcode: _validEan,
  name: 'Sample Masala Noodles',
  brand: 'Sample Brands',
  imageUrl: null,
  nutrition: const Nutrition(
    calories: 380,
    protein: 8,
    fat: 14,
    saturatedFat: 6,
    carbohydrates: 55,
    sugar: 5,
    fiber: 2,
    sodium: 1320,
    servingSize: '100 g',
  ),
  ingredients: [
    Ingredient(id: 'wheat_flour', name: 'Wheat flour'),
    Ingredient(id: 'palm_oil', name: 'Palm oil'),
    Ingredient(id: 'salt', name: 'Salt'),
    Ingredient(id: 'spices', name: 'Spices'),
  ],
  country: 'IN',
);

/// Fakes the scan-history controller with a fixed list.
class _FakeHistoryController extends ScanHistoryController {
  _FakeHistoryController(this.scans);

  final List<ScanHistory> scans;

  @override
  Future<List<ScanHistory>> build() async => scans;
}

void main() {
  group('OnboardingScreen', () {
    Future<void> pumpOnboarding(
      WidgetTester tester, {
      AuthenticationService? authenticationService,
    }) async {
      final service = authenticationService ?? _MockAuthenticationService();
      if (authenticationService == null) {
        when(() => service.currentUser).thenReturn(null);
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authenticationServiceProvider.overrideWithValue(service)],
          child: const MaterialApp(home: OnboardingScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the first feature slide', (tester) async {
      await pumpOnboarding(tester);
      expect(find.text('Scan any barcode'), findsOneWidget);
    });

    testWidgets('Next advances through all slides', (tester) async {
      await pumpOnboarding(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Understand what’s inside'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Make informed choices'), findsOneWidget);
    });

    testWidgets('Skip intro opens auth choices instead of the app', (
      tester,
    ) async {
      await pumpOnboarding(tester);

      await tester.tap(find.text('Skip intro'));
      await tester.pumpAndSettle();

      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
    });

    testWidgets('last slide offers the auth actions', (tester) async {
      await pumpOnboarding(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();

      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Sign in with email'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('signed-in user can continue or sign out before guest mode', (
      tester,
    ) async {
      final service = _MockAuthenticationService();
      AuthUser? currentUser = const AuthUser(
        uid: 'account-uid',
        provider: AuthProvider.google,
        email: 'user@example.com',
      );
      when(() => service.currentUser).thenAnswer((_) => currentUser);
      when(() => service.signOut()).thenAnswer((_) async {
        currentUser = null;
        return const Success<void>(null);
      });

      await pumpOnboarding(tester, authenticationService: service);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();

      expect(find.text('Signed in as user@example.com'), findsOneWidget);
      expect(find.text('Continue with existing account'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Continue as guest'), findsNothing);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();

      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.text('Continue with existing account'), findsNothing);
      verify(() => service.signOut()).called(1);
    });
  });

  group('ProductDetailScreen', () {
    testWidgets('renders the full product profile', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productDetailProvider.overrideWith(
              (ref, barcode) async => _product,
            ),
            isFavoriteProvider.overrideWith((ref, barcode) => false),
          ],
          child: const MaterialApp(
            home: ProductDetailScreen(barcode: _validEan),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sample Masala Noodles'), findsOneWidget);
      expect(find.text('Sample Brands'), findsOneWidget);
      expect(find.text('Health assessment'), findsOneWidget);
      expect(find.text('Nutrition facts'), findsOneWidget);
      expect(find.text('Ingredients'), findsOneWidget);
      expect(find.byType(HealthScoreGauge), findsOneWidget);
    });

    testWidgets('shows the not-found state for unknown barcodes', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productDetailProvider.overrideWith(
              (ref, barcode) async => throw const NotFoundFailure('not found'),
            ),
            isFavoriteProvider.overrideWith((ref, barcode) => false),
          ],
          child: const MaterialApp(
            home: ProductDetailScreen(barcode: _validEan),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Product not found'), findsOneWidget);
    });

    testWidgets('shows the retry state for a non-not-found failure', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productDetailProvider.overrideWith(
              (ref, barcode) async => throw const NetworkFailure('offline'),
            ),
            isFavoriteProvider.overrideWith((ref, barcode) => false),
          ],
          child: const MaterialApp(
            home: ProductDetailScreen(barcode: _validEan),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Could not load this product'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('HistoryScreen', () {
    testWidgets('shows the empty state with no scans', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scanHistoryControllerProvider.overrideWith(
              () => _FakeHistoryController(const []),
            ),
          ],
          child: const MaterialApp(home: HistoryScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No scans yet'), findsOneWidget);
    });

    testWidgets('lists recorded scans with their health scores', (
      tester,
    ) async {
      final scan = ScanHistory(
        userId: '',
        barcode: _validEan,
        scanTime: DateTime(2026, 1, 1),
        productName: 'Sample Masala Noodles',
        healthScore: HealthScore(overallScore: 45),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scanHistoryControllerProvider.overrideWith(
              () => _FakeHistoryController([scan]),
            ),
          ],
          child: const MaterialApp(home: HistoryScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sample Masala Noodles'), findsOneWidget);
      expect(find.text('45'), findsOneWidget);
    });
  });

  group('ManualEntryScreen', () {
    testWidgets('rejects an invalid EAN-13 checksum', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ManualEntryScreen()));

      await tester.enterText(find.byType(TextFormField), '8901058202541');
      await tester.tap(find.text('Look up product'));
      await tester.pumpAndSettle();

      expect(find.textContaining('checksum'), findsOneWidget);
    });
  });
}
