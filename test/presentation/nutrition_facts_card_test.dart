import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/presentation/widgets/nutrition_facts_card.dart';

void main() {
  testWidgets(
    'shows a package-sized estimate and recalculates a custom portion',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NutritionFactsCard(
              nutrition: Nutrition(
                calories: 400,
                sodium: 600,
                servingSize: '1 packet (50 g)',
              ),
            ),
          ),
        ),
      );

      expect(
        find.text(
          'Source values are per 100 g. Package serving: 1 packet (50 g).',
        ),
        findsOneWidget,
      );
      expect(find.text('200 kcal'), findsOneWidget);
      expect(find.text('300 mg'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '200');
      await tester.pump();

      expect(find.text('800 kcal'), findsOneWidget);
      expect(find.text('1200 mg'), findsOneWidget);
    },
  );
}
