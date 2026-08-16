import '../../../../domain/entities/scan_record.dart';
import '../../../../models/health_score.dart';
import '../../../../models/product.dart';
import '../../../../shared/enums/search_status.dart';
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
///   "userId": "abc123",
///   "productName": "Maggi 2 Minute Noodles Masala",
///   "image": "https://...",
///   "healthScore": { ... },
///   "searchStatus": "found",
///   "product": {ProductConverter map}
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

    HealthScore? healthScore;
    final healthScoreMap = map['healthScore'];
    if (healthScoreMap is Map) {
      healthScore = HealthScore.fromJson(Map<String, dynamic>.from(healthScoreMap));
    }

    final searchStatusRaw = map['searchStatus'] as String?;
    final searchStatus = searchStatusRaw != null
        ? SearchStatus.values.firstWhere(
            (s) => s.name == searchStatusRaw,
            orElse: () => SearchStatus.found,
          )
        : null;

    DateTime? syncedAt;
    final syncedAtRaw = map['syncedAt'];
    if (syncedAtRaw is String) {
      syncedAt = DateTime.tryParse(syncedAtRaw);
    } else if (syncedAtRaw is int) {
      syncedAt = DateTime.fromMillisecondsSinceEpoch(syncedAtRaw);
    }

    return ScanRecord(
      barcode: map['barcode'] as String,
      scannedAt: DateTime.tryParse(map['scannedAt'] as String? ?? '') ??
          DateTime.now(),
      method: method,
      product: product,
      userId: map['userId'] as String?,
      productName: map['productName'] as String?,
      image: map['image'] as String?,
      healthScore: healthScore,
      searchStatus: searchStatus,
      deviceId: map['deviceId'] as String?,
      syncedAt: syncedAt,
    );
  }

  @override
  Map<String, dynamic> toMap(ScanRecord model) {
    return {
      'barcode': model.barcode,
      'scannedAt': model.scannedAt.toIso8601String(),
      'method': model.method.name,
      'userId': model.userId,
      'productName': model.productName,
      'image': model.image,
      'healthScore': model.healthScore?.toJson(),
      'searchStatus': model.searchStatus?.name,
      'product': model.product == null
          ? null
          : _productConverter.toMap(model.product!),
      'deviceId': model.deviceId,
      'syncedAt': model.syncedAt?.toIso8601String(),
    };
  }
}