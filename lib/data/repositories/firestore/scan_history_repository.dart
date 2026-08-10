import '../../../core/utils/result.dart';
import '../../../models/scan_history.dart';

/// Firestore repository contract for the top-level `scan_history` collection.
///
/// Data-layer contract operating on the shared Freezed [ScanHistory] model.
/// No implementation here — Firestore implementations are wired via Riverpod
/// providers.
///
/// Note: the legacy domain `ScanHistoryRepository` in `lib/domain/repositories/`
/// targets local Hive persistence; this contract is the Firestore variant.
abstract interface class ScanHistoryRepository {
  /// Creates a scan-history document with an auto-generated ID.
  ///
  /// Returns the generated document ID.
  Future<Result<String>> addScan(ScanHistory scan);

  /// Reads a scan-history document by id.
  ///
  /// Returns `Success(null)` when no document exists.
  Future<Result<ScanHistory?>> getScan(String scanId);

  /// Deletes a scan-history document. No-op when absent.
  Future<Result<void>> deleteScan(String scanId);

  /// Whether a scan-history document exists.
  Future<Result<bool>> scanExists(String scanId);
}