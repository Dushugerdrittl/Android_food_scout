import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/user_preferences.dart';
import 'package:scout_analysis/presentation/widgets/food_profile_card.dart';

void main() {
  testWidgets('warns about ingredient matches without claiming safety', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FoodProfileCard(
            product: Product(
              barcode: '123',
              name: 'Snack',
              ingredients: [Ingredient(id: 'peanut', name: 'Peanut flour')],
            ),
            preferences: UserPreferences(allergens: ['peanut']),
          ),
        ),
      ),
    );

    expect(
      find.textContaining('Possible match in listed ingredients'),
      findsOneWidget,
    );
    expect(find.textContaining('verify the package'), findsOneWidget);
    expect(find.textContaining('safe'), findsNothing);
  });

  testWidgets('labels missing ingredient information as unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FoodProfileCard(
            product: Product(barcode: '123', name: 'Unknown'),
            preferences: UserPreferences(allergens: ['peanut']),
          ),
        ),
      ),
    );

    expect(find.textContaining('Allergen check unavailable'), findsOneWidget);
  });
}
