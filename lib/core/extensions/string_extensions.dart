/// String/DateTime convenience extensions used across the app.
extension StringX on String {
  /// True when the string is null-like or whitespace-only.
  bool get isBlank => trim().isEmpty;

  /// Capitalises the first letter (English).
  String get capitalize =>
      isBlank ? this : '${this[0].toUpperCase()}${substring(1)}';
}

extension DateTimeX on DateTime {
  /// Relative Indian-friendly label ("today", "yesterday", else dd MMM).
  String get relativeLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final value = DateTime(year, month, day);
    final diff = today.difference(value).inDays;
    return switch (diff) {
      0 => 'today',
      1 => 'yesterday',
      _ => '$day ${_months[month - 1]} $year',
    };
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
}