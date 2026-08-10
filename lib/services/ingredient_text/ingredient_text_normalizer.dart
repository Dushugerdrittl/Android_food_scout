/// Pure, SDK-free text normalization for OCR output.
///
/// Collapses Google ML Kit block texts into a single plain-text string:
/// - each block is trimmed; whitespace-only blocks are dropped
/// - horizontal whitespace runs (spaces, tabs, non-breaking spaces) collapse
///   to a single space
/// - identical lines within a block are deduplicated (OCR frequently repeats
///   the same line) — first occurrence order is preserved
/// - blank-line runs within a block collapse to a single paragraph break
/// - surviving blocks are joined with one blank line (`\n\n`) as the
///   paragraph separator
/// - the final string is trimmed
///
/// Pure function: no `google_mlkit_*` imports, fully unit-testable. The ML Kit
/// adapter maps `RecognizedText.blocks` to `List<String>` and calls this.
String normalizeRecognizedText(List<String> blockTexts) {
  final horizontalWhitespace = RegExp(r'[ \t\u00A0]+');

  final kept = <String>[];
  for (final block in blockTexts) {
    final collapsed = block.replaceAll(horizontalWhitespace, ' ').trim();
    if (collapsed.isEmpty) continue;

    // Dedupe repeated lines while keeping paragraph breaks: blank lines
    // collapse to a single separator, non-empty duplicates are dropped.
    final uniqueLines = <String>[];
    final seen = <String>{};
    var pendingBlank = false;

    for (final rawLine in collapsed.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        pendingBlank = true;
        continue;
      }
      if (pendingBlank && uniqueLines.isNotEmpty) {
        uniqueLines.add('');
      }
      pendingBlank = false;
      if (seen.add(line.toLowerCase())) {
        uniqueLines.add(line);
      }
    }

    final blockText = uniqueLines.join('\n').trim();
    if (blockText.isNotEmpty) {
      kept.add(blockText);
    }
  }

  return kept.join('\n\n');
}
