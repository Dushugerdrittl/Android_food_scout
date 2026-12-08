import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/user_choice.dart';
import 'package:scout_analysis/presentation/providers/auth_providers.dart';
import 'package:scout_analysis/presentation/providers/user_choice_history_provider.dart';
import 'package:scout_analysis/presentation/widgets/log_food_button.dart';

class _FakeChoiceHistoryNotifier extends UserChoiceHistoryNotifier {
  Product? loggedProduct;
  double? loggedGrams;

  @override
  Future<List<UserChoice>> build() async => const [];

  @override
  Future<void> recordFoodConsumed({
    required Product product,
    required double grams,
  }) async {
    loggedProduct = product;
    loggedGrams = grams;
  }
}

void main() {
  testWidgets('requires an explicit serving amount before logging food', (
    tester,
  ) async {
    final notifier = _FakeChoiceHistoryNotifier();
    const product = Product(barcode: '123', name: 'Snack');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userChoiceHistoryProvider.overrideWith(() => notifier),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          home: Scaffold(body: LogFoodButton(product: product)),
        ),
      ),
    );

    await tester.tap(find.text('Log as eaten'));
    await tester.pumpAndSettle();
    expect(find.text('Log food you ate'), findsOneWidget);
    expect(notifier.loggedProduct, isNull);

    await tester.enterText(find.byType(TextFormField), '75');
    await tester.tap(find.text('Add to food log'));
    await tester.pumpAndSettle();

    expect(notifier.loggedProduct, product);
    expect(notifier.loggedGrams, 75);
    expect(find.text('Added to your food log'), findsOneWidget);
  });
}
