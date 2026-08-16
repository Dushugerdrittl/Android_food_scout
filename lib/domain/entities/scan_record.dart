import '../../models/health_score.dart';
import '../../models/product.dart';
import '../../shared/enums/search_status.dart';

/// Scan-method enum describing how a barcode was captured.
enum ScanMethod { camera, manualEntry, ocrImport }

/// Domain entity for a single user scan in history.
///
/// This is the cloud-backed representation. It intentionally overlaps with
/// [ScanHistory] but lives in `domain/` so the Firestore layer can serialize
/// it without importing UI models.
class ScanRecord {
  const ScanRecord({
    required this.barcode,
    required this.scannedAt,
    required this.method,
    this.product,
    this.userId,
    this.productName,
    this.image,
    this.healthScore,
    this.searchStatus,
    this.deviceId,
    this.syncedAt,
  });

  /// EAN-13 barcode.
  final String barcode;

  /// When the product was scanned (UTC).
  final DateTime scannedAt;

  /// How the barcode was captured.
  final ScanMethod method;

  /// Resolved product (null when unknown at scan time).
  final Product? product;

  /// Owning user's UID.
  final String? userId;

  /// Product name as scanned.
  final String? productName;

  /// Packaging/label image URL.
  final String? image;

  /// Health assessment computed at scan time.
  final HealthScore? healthScore;

  /// Outcome of the search.
  final SearchStatus? searchStatus;

  /// Device that recorded this scan (for multi-device traceability).
  final String? deviceId;

  /// When this scan was last synced to Firestore.
  final DateTime? syncedAt;
}
