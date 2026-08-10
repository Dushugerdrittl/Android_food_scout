import '../../models/product.dart';

/// Scan-method enum describing how a barcode was captured.
enum ScanMethod { camera, manualEntry, ocrImport }

/// Domain entity for a single user scan in history.
class ScanRecord {
  const ScanRecord({
    required this.barcode,
    required this.scannedAt,
    required this.method,
    this.product,
  });

  final String barcode;
  final DateTime scannedAt;
  final ScanMethod method;

  /// Product resolved for the scan (null when unknown at scan time).
  final Product? product;
}