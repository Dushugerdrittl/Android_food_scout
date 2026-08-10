import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/services/ingredient_text/ingredient_text_parser.dart';

void main() {
  group('parseIngredientText', () {
    test('parses comma-separated ingredients in label order', () {
      final ingredients = parseIngredientText('Sugar, Salt, Palm Oil');

      expect(ingredients, hasLength(3));
      expect(ingredients[0].name, 'Sugar');
      expect(ingredients[1].name, 'Salt');
      expect(ingredients[2].name, 'Palm Oil');
    });

    test('parses newline-separated ingredients', () {
      final ingredients = parseIngredientText('Sugar\nSalt\nPalm Oil');

      expect(ingredients.map((e) => e.name), ['Sugar', 'Salt', 'Palm Oil']);
    });

    test('trims whitespace and drops empty entries', () {
      final ingredients = parseIngredientText(' Sugar ,  Salt ,, Palm Oil ');

      expect(ingredients.map((e) => e.name), ['Sugar', 'Salt', 'Palm Oil']);
    });

    test('deduplicates case-insensitively keeping first occurrence', () {
      final ingredients = parseIngredientText('Sugar, SUGAR, Salt, sugar');

      expect(ingredients.map((e) => e.name), ['Sugar', 'Salt']);
    });

    test('strips parenthesised quantity annotations', () {
      final ingredients = parseIngredientText(
        'Sugar (50%), Salt (2% or less), E440',
      );

      expect(ingredients.map((e) => e.name), ['Sugar', 'Salt', 'E440']);
    });

    test('strips bare percentage quantities', () {
      final ingredients = parseIngredientText('Sugar 50%, Salt 2%');

      expect(ingredients.map((e) => e.name), ['Sugar', 'Salt']);
    });

    test('strips contains/less-than quantity clauses', () {
      final ingredients = parseIngredientText(
        'Contains 2% or less of: Salt, Sugar',
      );

      expect(ingredients.map((e) => e.name), ['Salt', 'Sugar']);
    });

    test('strips asterisk markers', () {
      final ingredients = parseIngredientText('Sugar*, Salt*');

      expect(ingredients.map((e) => e.name), ['Sugar', 'Salt']);
    });

    test('collapses whitespace runs inside an entry', () {
      final ingredients = parseIngredientText('Palm   Oil');

      expect(ingredients.single.name, 'Palm Oil');
    });

    test('returns empty list for empty or noise-only input', () {
      expect(parseIngredientText(''), isEmpty);
      expect(parseIngredientText('  , ,  '), isEmpty);
    });

    test('generates a stable slug id', () {
      final ingredients = parseIngredientText('Sugar (brown)');

      expect(ingredients.single.id, 'sugar-brown');
    });
  });
}