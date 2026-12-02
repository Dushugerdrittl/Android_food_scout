import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/presentation/widgets/auth_sheet.dart';

void main() {
  testWidgets('email sheet clearly switches between sign-in and sign-up', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showEmailAuthSheet(
                context,
                onSubmit: (_, _, {isSignUp = false}) async {},
              ),
              child: const Text('Open auth'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open auth'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Already have an account? Sign in'), findsOneWidget);
  });

  testWidgets('email sheet can open directly in account creation mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showEmailAuthSheet(
                context,
                initialIsSignUp: true,
                onSubmit: (_, _, {isSignUp = false}) async {},
              ),
              child: const Text('Create'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Already have an account? Sign in'), findsOneWidget);
  });
}
