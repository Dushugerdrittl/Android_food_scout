import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/app/app.dart';
import 'package:scout_analysis/core/constants/app_strings.dart';
import 'package:scout_analysis/presentation/providers/auth_providers.dart';
import 'package:scout_analysis/presentation/providers/splash_provider.dart';
import 'package:scout_analysis/presentation/screens/onboarding_screen.dart';
import 'package:scout_analysis/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('splash shows the brand while bootstrapping', (tester) async {
    // A bootstrap that never completes keeps the splash on screen.
    final never = Completer<void>().future;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashBootstrapProvider.overrideWithValue(() => never),
        ],
        child: const MaterialApp(home: SplashScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.tagline), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('splash skips its entrance animation when motion is disabled',
      (tester) async {
    final never = Completer<void>().future;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashBootstrapProvider.overrideWithValue(() => never),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const SplashScreen(),
          ),
        ),
      ),
    );

    final fadeFinder = find.descendant(
      of: find.byType(SplashScreen),
      matching: find.byType(FadeTransition),
    );
    final fade = tester.widget<FadeTransition>(fadeFinder);
    expect(fade.opacity.value, 1);
  });

  testWidgets('splash hands off to onboarding when bootstrap completes',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashBootstrapProvider.overrideWithValue(() async {}),
          currentUserProvider.overrideWithValue(null),
        ],
        child: const ScoutApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });
}
