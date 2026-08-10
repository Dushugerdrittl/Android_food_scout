/// The barcode formats the scanner accepts.
///
/// A vendor-free subset of [mobile_scanner.BarcodeFormat] limited to the
/// product-code formats found on packaged food (EAN-13 most common in India,
/// UPC on imported goods, ITF/Code 128 on shipping cartons). Anything else
/// (QR, Aztec, …) is ignored so a scan always returns a product barcode.
enum BarcodeScanFormat { ean13, ean8, upcA, upcE, itf14, code128, unknown }

/// A single successful barcode read — **value only**, no image, no geometry.
///
/// This is the vendor-agnostic payload emitted by [BarcodeScannerService].
class BarcodeScan {
  const BarcodeScan({
    required this.value,
    this.format = BarcodeScanFormat.unknown,
  });

  /// Trimmed barcode payload (EAN-13, UPC-A, …).
  final String value;

  /// Detected symbology; [BarcodeScanFormat.unknown] if the vendor could not
  /// classify it.
  final BarcodeScanFormat format;

  @override
  bool operator ==(Object other) =>
      other is BarcodeScan && other.value == value && other.format == format;

  @override
  int get hashCode => Object.hash(value, format);

  @override
  String toString() => 'BarcodeScan($value, ${format.name})';
}