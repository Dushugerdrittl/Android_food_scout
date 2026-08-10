/// Validation helpers for barcode input.
abstract final class Validators {
  /// Validates an EAN-13 barcode checksum (the standard for Indian packaged
  /// foods). Returns `true` for a well-formed EAN-13 string.
  static bool isValidEan13(String barcode) {
    if (barcode.length != 13 || !RegExp(r'^\d{13}$').hasMatch(barcode)) {
      return false;
    }
    // Sum: odd positions (1st,3rd,...,11th) weight 1, even positions weight 3.
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final digit = barcode.codeUnitAt(i) - 0x30;
      sum += (i.isEven) ? digit : digit * 3;
    }
    final checkDigit = (10 - (sum % 10)) % 10;
    return checkDigit == barcode.codeUnitAt(12) - 0x30;
  }

  /// Normalises raw scanner/OCR output (strip dashes, spaces, prefixes).
  static String cleanBarcode(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-]'), '');
    return cleaned;
  }
}