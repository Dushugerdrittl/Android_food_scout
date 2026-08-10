/// Camera/scanner platform failure surfaced through [BarcodeScannerService].
class ScannerException implements Exception {
  const ScannerException(this.message);

  /// A camera-permission problem (denied or permanently denied).
  const ScannerException.permissionDenied()
      : message = 'Camera permission was denied.';

  final String message;

  @override
  String toString() => 'ScannerException: $message';
}