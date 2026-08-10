import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/services/ingredient_text/ingredient_text_normalizer.dart';

void main() {
  group('normalizeRecognizedText', () {
    test('returns a single block trimmed', () {
      expect(normalizeRecognizedText(['  Sugars  ']), 'Sugars');
    });

    test('joins multiple blocks with a blank line', () {
      expect(
        normalizeRecognizedText([
          'Ingredient list:',
          'Sugars, salt and spices',
        ]),
        'Ingredient list:\n\nSugars, salt and spices',
      );
    });

    test('collapses horizontal whitespace runs to a single space', () {
      expect(
        normalizeRecognizedText(['Sugar   (50%)\tE440']),
        'Sugar (50%) E440',
      );
    });

    test('collapses non-breaking spaces to a single space', () {
      expect(
        normalizeRecognizedText(['Sugar\u00A0\u00A0salt']),
        'Sugar salt',
      );
    });

    test('drops whitespace-only blocks', () {
      expect(
        normalizeRecognizedText(['Ingredients:', '   ', '', 'Sugar']),
        'Ingredients:\n\nSugar',
      );
    });

    test('returns empty string when no recognizable text', () {
      expect(normalizeRecognizedText([]), '');
      expect(normalizeRecognizedText(['   ', '\n\t']), '');
    });

    test('collapses runs of 3+ newlines to a single blank line', () {
      expect(
        normalizeRecognizedText(['Line1\n\n\n\nLine2']),
        'Line1\n\nLine2',
      );
    });

    test('trims leading and trailing whitespace from the final result', () {
      expect(
        normalizeRecognizedText(['  Sugar\n  ']),
        'Sugar',
      );
    });

    test('removes duplicate lines within a block (first occurrence wins)', () {
      expect(
        normalizeRecognizedText([
          'Sugars\nSugars\nSalt\nSugars',
        ]),
        'Sugars\nSalt',
      );
    });

    test('dedupe is case-insensitive', () {
      expect(
        normalizeRecognizedText(['Palm Oil\npalm oil\nPalm oil']),
        'Palm Oil',
      );
    });
  });
}