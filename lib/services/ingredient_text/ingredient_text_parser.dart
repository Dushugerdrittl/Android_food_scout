import '../../models/ingredient.dart';

/// Pure, SDK-free structured ingredient parser.
///
/// Converts OCR'd ingredient-label text into a structured [List] of
/// [Ingredient] models:
/// - splits on commas and line breaks (ingredient lists are comma-separated)
/// - trims each entry and drops empties
/// - strips quantity annotations such as `(50%)`, `50%`, `2%`, `(2%)`,
///   `contains 2% or less of`, `less than 2% of`, `*`, and other label noise
/// - collapses runs of whitespace
/// - deduplicates case-insensitively (first occurrence wins)
///
/// Pure function: no `google_mlkit_*` imports, fully unit-testable. The
/// [IngredientTextProvider] adapter uses this to return structured data.
List<Ingredient> parseIngredientText(String text) {
  final entries = <String>[];

  for (final raw in text.split(RegExp(r'[,\n]'))) {
    final cleaned = _cleanEntry(raw);
    if (cleaned.isNotEmpty) {
      entries.add(cleaned);
    }
  }

  final ingredients = <Ingredient>[];
  final seen = <String>{};
  for (final entry in entries) {
    if (seen.add(entry.toLowerCase())) {
      ingredients.add(
        Ingredient(
          id: entry.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
          name: entry,
        ),
      );
    }
  }
  return ingredients;
}

String _cleanEntry(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return '';

  // Collapse horizontal whitespace (including non-breaking spaces).
  value = value.replaceAll(RegExp(r'[ \t\u00A0]+'), ' ');

  // Strip parenthesised quantities: "(50%)" and "(2% or less)".
  value = value.replaceAll(RegExp(r'\s*\(\s*[0-9]+[.,]?[0-9]*\s*%[^)]*\)'), '');

  // Strip leading "Contains 2% or less of:" / "less than 2% of" clauses.
  // Must run before the bare-% strip below, which would otherwise consume
  // the quantity and leave the clause unmatched.
  value = value.replaceAll(
    RegExp(
      r'^\s*(?:contains\s+)?(?:less\s+than\s+)?[0-9]+[.,]?[0-9]*\s*%\s*(?:or\s+less\s+)?(?:of\s*:?\s*)?',
      caseSensitive: false,
    ),
    '',
  );

  // Strip any remaining bare quantities: "50%", "2%", "0.5%".
  value = value.replaceAll(RegExp(r'\s*[0-9]+[.,]?[0-9]*\s*%'), '');

  // Strip any remaining parentheses and asterisk quantity markers.
  value = value.replaceAll(RegExp(r'[()*]'), '');

  value = value.trim();

  // Repeated separators can leave stray punctuation after the above.
  value = value.replaceAll(RegExp(r'[-,]{2,}'), '-');
  value = value.trim();

  return value;
}