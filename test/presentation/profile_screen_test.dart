import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/domain/entities/auth_user.dart';
import 'package:scout_analysis/domain/repositories/authentication_service.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/models/user_preferences.dart';
import 'package:scout_analysis/presentation/providers/auth_providers.dart';
import 'package:scout_analysis/presentation/providers/favorites_provider.dart';
import 'package:scout_analysis/presentation/providers/legacy_scan_migration_provider.dart';
import 'package:scout_analysis/presentation/providers/synced_history_providers.dart';
import 'package:scout_analysis/presentation/providers/user_preferences_provider.dart';
import 'package:scout_analysis/presentation/screens/profile_screen.dart';
import 'package:scout_analysis/services/cache/scan_store.dart';
import 'package:scout_analysis/shared/enums/auth_provider.dart';

class _FakePreferencesNotifier extends UserPreferencesNotifier {
  @override
  Future<UserPreferences> build() async => const UserPreferences();
}

class _MockAuthenticationService extends Mock
    implements AuthenticationService {}

Future<void> _pumpProfile(
  WidgetTester tester, {
  required Stream<AuthUser?> authState,
  required AuthUser? currentUser,
  AsyncValue<List<ScanHistory>>? scans,
  AsyncValue<List<String>>? favorites,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => authState),
        currentUserProvider.overrideWithValue(currentUser),
        authAwareScanHistoryProvider.overrideWithValue(
          scans ?? const AsyncData(<ScanHistory>[]),
        ),
        favoritesProvider.overrideWithValue(
          favorites ?? const AsyncData(<String>[]),
        ),
        userPreferencesProvider.overrideWith(_FakePreferencesNotifier.new),
        legacyUnownedScansProvider.overrideWith(
          (ref, ownerUid) async => const <ScanHistory>[],
        ),
        scanStoreDiagnosticsProvider.overrideWith(
          (ref, ownerUid) async => const ScanStoreDiagnostics(
            accountOwnedCount: 0,
            legacyUnownedCount: 0,
            unreadableCount: 0,
          ),
        ),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const firebaseGuest = AuthUser(
    uid: 'firebase-guest',
    provider: AuthProvider.anonymous,
    hasCloudIdentity: true,
  );
  const localGuest = AuthUser(
    uid: 'local-guest',
    provider: AuthProvider.anonymous,
  );
  const account = AuthUser(
    uid: 'account-uid',
    provider: AuthProvider.google,
    email: 'person@example.com',
    hasCloudIdentity: true,
  );

  testWidgets('guest profile does not offer switching to guest again', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      authState: Stream.value(firebaseGuest),
      currentUser: firebaseGuest,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();

    expect(find.text('Switch to guest'), findsNothing);
    expect(find.text('Guest history is tied to this session'), findsOneWidget);
    expect(
      find.textContaining('Link a new account to keep access across devices'),
      findsOneWidget,
    );
    expect(find.textContaining('Saved to this guest session'), findsOneWidget);
  });

  testWidgets('linked account shows account-only guest-switch action', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      authState: Stream.value(account),
      currentUser: account,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();

    expect(find.text('Switch to guest'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Scan history syncs across devices'), findsOneWidget);
    expect(find.text('Saved to your account when signed in'), findsOneWidget);
  });

  testWidgets('food profile offers allergy and nutrition goal reminders', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      authState: Stream.value(localGuest),
      currentUser: localGuest,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food & health profile'));
    await tester.pumpAndSettle();

    expect(find.text('Peanuts'), findsOneWidget);
    expect(find.text('Wheat and gluten'), findsOneWidget);
    expect(find.text('Pay attention to sodium'), findsOneWidget);
    expect(
      find.textContaining('always check the package label'),
      findsOneWidget,
    );
  });

  testWidgets('sign out returns the user to authentication choices', (
    tester,
  ) async {
    final service = _MockAuthenticationService();
    when(() => service.currentUser).thenReturn(account);
    when(
      () => service.authStateChanges,
    ).thenAnswer((_) => Stream<AuthUser?>.value(account));
    when(
      () => service.signOut(),
    ).thenAnswer((_) async => const Success<void>(null));
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const Text('Authentication choices'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationServiceProvider.overrideWithValue(service),
          authAwareScanHistoryProvider.overrideWithValue(
            const AsyncData(<ScanHistory>[]),
          ),
          favoritesProvider.overrideWithValue(const AsyncData(<String>[])),
          userPreferencesProvider.overrideWith(_FakePreferencesNotifier.new),
          legacyUnownedScansProvider.overrideWith(
            (ref, ownerUid) async => const <ScanHistory>[],
          ),
          scanStoreDiagnosticsProvider.overrideWith(
            (ref, ownerUid) async => const ScanStoreDiagnostics(
              accountOwnedCount: 0,
              legacyUnownedCount: 0,
              unreadableCount: 0,
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Authentication choices'), findsOneWidget);
    verify(() => service.signOut()).called(1);
  });

  testWidgets('auth stream error retains the current guest state', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      authState: Stream.error(StateError('temporary auth failure')),
      currentUser: firebaseGuest,
    );

    expect(find.text('Guest user'), findsOneWidget);
    expect(find.text('Account status could not refresh'), findsOneWidget);
    expect(find.text('Continue as guest'), findsNothing);
    expect(find.text('Switch to guest'), findsNothing);
  });

  testWidgets('auth stream error without a session shows retry, not sign-in', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      authState: Stream.error(StateError('temporary auth failure')),
      currentUser: null,
    );

    expect(find.text('Could not check your account status.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Continue as guest'), findsNothing);
  });

  testWidgets('failed profile counts expose retry actions', (tester) async {
    final error = StateError('offline');
    await _pumpProfile(
      tester,
      authState: Stream.value(localGuest),
      currentUser: localGuest,
      scans: AsyncError(error, StackTrace.current),
      favorites: AsyncError(error, StackTrace.current),
    );

    expect(
      find.byTooltip('Could not load scan count. Tap to retry.'),
      findsOneWidget,
    );
    expect(
      find.byTooltip('Could not load favorites count. Tap to retry.'),
      findsOneWidget,
    );
  });
}
