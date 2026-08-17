import 'package:freezed_annotation/freezed_annotation.dart';

import 'health_score.dart';
import '../domain/entities/scan_record.dart';
import '../shared/enums/search_status.dart';

part 'scan_history.freezed.dart';
part 'scan_history.g.dart';

/// Immutable, JSON-serializable scan-history model (shared cross-feature DTO).
///
/// Generated with Freezed + json_serializable (ADR-05):
/// - value equality via `==`/`hashCode`
/// - `copyWith` for non-destructive updates
/// - version-tolerant `fromJson`/`toJson`
///
/// `explicitToJson: true` makes nested value objects (e.g. [HealthScore])
/// serialize through their own `toJson()`. DateTime fields serialize as
/// ISO-8601 strings by default. No business logic lives here.
@freezed
abstract class ScanHistory with _$ScanHistory {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory ScanHistory({
    /// Owning user's UID. Empty for guest users.
    @Default('') String userId,

    /// EAN-13 (or GTIN) barcode of the scanned product.
    required String barcode,

    /// When the product was scanned (UTC).
    required DateTime scanTime,

    /// Product name as scanned, e.g. 'Maggi 2 Minute Noodles Masala'.
    String? productName,

    /// Packaging/label image URL.
    String? image,

    /// Health assessment computed at scan time.
    HealthScore? healthScore,

    /// Outcome of the search (found / not found / error) — used to color-code
    /// history entries. Defaults to [SearchStatus.found] so existing records
    /// without this field render green.
    @Default(SearchStatus.found) SearchStatus searchStatus,
  }) = _ScanHistory;

  factory ScanHistory.fromJson(Map<String, dynamic> json) =>
      _$ScanHistoryFromJson(json);
}

extension ScanHistoryCloudExtensions on ScanHistory {
  ScanRecord toScanRecord() {
    return ScanRecord(
      barcode: barcode,
      scannedAt: scanTime,
      method: ScanMethod.camera,
      product: null,
      userId: userId,
      productName: productName,
      image: image,
      healthScore: healthScore,
      searchStatus: searchStatus,
    );
  }
}