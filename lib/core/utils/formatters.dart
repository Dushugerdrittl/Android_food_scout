/// Formatting helpers for nutrition values and Indian units (per FSSAI rules).
abstract final class Formatters {
  /// Normalises a raw volume/weight string ("500 ml", "1.2kg") into a
  /// comparable value + canonical unit.
  static (double, String) parseServingSize(String raw) {
    final match = RegExp(r'([\d.]+)\s*([gGkKmMlL]+)').firstMatch(raw);
    if (match == null) return (0, '');
    final value = double.tryParse(match.group(1)!) ?? 0;
    final unit = match.group(2)!.toLowerCase();
    return (value, unit);
  }

  /// Converts grams to Indian-friendly display ("500 g" → "500g").
  static String formatWeight(double grams) {
    if (grams >= 1000) {
      return '${(grams / 1000).toStringAsFixed(1).replaceFirst('.0', '')} kg';
    }
    return '${grams.toStringAsFixed(0)} g';
  }

  /// Formats a date in Indian-friendly format (dd MMM yyyy).
  static String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }
}