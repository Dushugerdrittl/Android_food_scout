import '../../../../domain/entities/scan_record.dart';
import '../../../../models/product.dart';
import '../firestore_converter.dart';
import 'product_converter.dart';

/// [FirestoreConverter] for [ScanRecord].
///
/// Scan history is stored per user as `users/{uid}/scans/{scanId}` documents:
/// ```json
/// {
///   "barcode": "8901058000818",
///   "scannedAt": "2026-08-04T17:00:00.000Z",
///   "method": "camera",
///   "product": {ProductConverter map}   // only when resolved at scan time
/// }
/// ```
/// `scannedAt` is stored as an ISO-8601 string via [DateTime.toIso8601String]
/// so this converter stays pure Dart (no `Timestamp` dependency).
class ScanRecordConverter implements FirestoreConverter<ScanRecord> {
  const ScanRecordConverter();

  static const ScanRecordConverter instance = ScanRecordConverter();

  final ProductConverter _productConverter = const ProductConverter();

  @override
  ScanRecord fromMap(Map<String, dynamic> map, {String? documentId}) {
    final method = ScanMethod.values.firstWhere(
      (m) => m.name == map['method'],
      orElse: () => ScanMethod.camera,
    );

    Product? product;
    final productMap = map['product'];
    if (productMap is Map) {
      product = _productConverter.fromMap(
        Map<String, dynamic>.from(productMap),
      );
    }

    return ScanRecord(
      barcode: map['barcode'] as String,
      scannedAt: DateTime.tryParse(map['scannedAt'] as String? ?? '') ??
          DateTime.now(),
      method: method,
      product: product,
    );
  }

  @override
  Map<String, dynamic> toMap(ScanRecord model) {
    return {
      'barcode': model.barcode,
      'scannedAt': model.scannedAt.toIso8601String(),
      'method': model.method.name,
      'product': model.product == null
          ? null
          : _productConverter.toMap(model.product!),
    };
  }
}