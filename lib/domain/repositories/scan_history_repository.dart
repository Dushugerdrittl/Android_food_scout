import '../../core/utils/result.dart';
import '../entities/scan_record.dart';

/// Contract for scan-history persistence (Hive-backed, cloud sync later).
abstract interface class ScanHistoryRepository {
  /// Records a new scan.
  Future<Result<void>> addScan(ScanRecord record);

  /// Returns most-recent-first scans, optionally capped.
  Future<Result<List<ScanRecord>>> getRecentScans({int limit = 50});

  /// Clears the entire local history.
  Future<Result<void>> clearHistory();
}