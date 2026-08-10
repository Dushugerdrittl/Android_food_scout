import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import 'key_value_store.dart';

/// Contract for the on-device scan-history store.
///
/// Scans are written locally first (offline-first) with a `synced` flag;
/// [pendingSync] exposes entries the cloud-sync layer has not yet uploaded
/// (outbox pattern). Entries are keyed by `scanTime.microsecondsSinceEpoch`
/// so re-saving the same scan is idempotent.
abstract interface class ScanStore {
  /// Persists [scan] locally. Returns its local key.
  Future<Result<String>> save(ScanHistory scan);

  /// Most-recent-first scans, capped at [limit].
  Future<Result<List<ScanHistory>>> recent({int limit = 100});

  /// Scans not yet synced to the cloud (oldest first).
  Future<Result<List<ScanHistory>>> pendingSync();

  /// Marks the local scan [key] as synced after a successful cloud write.
  Future<Result<void>> markSynced(String key);

  /// Number of locally stored scans.
  Future<Result<int>> length();
}

/// Hive-backed [ScanStore].
///
/// Each entry is a map: `{'scan': <ScanHistory JSON>, 'synced': <bool>}`.
/// The box is bounded to [maxEntries] — oldest scans are dropped first.
class HiveScanStore implements ScanStore {
  HiveScanStore({
    required this._store,
    this.maxEntries = _defaultMaxEntries,
  });

  static const int _defaultMaxEntries = 500;

  /// Hard cap on locally stored scans; oldest entries are dropped beyond this.
  final int maxEntries;

  final KeyValueStore<Map<String, dynamic>> _store;

  static String _keyOf(ScanHistory scan) =>
      scan.scanTime.toUtc().microsecondsSinceEpoch.toString();

  @override
  Future<Result<String>> save(ScanHistory scan) async {
    try {
      final key = _keyOf(scan);
      await _store.put(key, {
        'scan': scan.toJson(),
        'synced': false,
      });
      await _trimToCapacity();
      return Success(key);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to save scan offline: $error'));
    }
  }

  @override
  Future<Result<List<ScanHistory>>> recent({int limit = 100}) async {
    try {
      final all = await _allScans();
      all.sort((a, b) => b.scanTime.compareTo(a.scanTime));
      final capped = limit <= 0 ? all : all.take(limit).toList();
      return Success(capped);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read scan history: $error'));
    }
  }

  @override
  Future<Result<List<ScanHistory>>> pendingSync() async {
    try {
      final pending = <ScanHistory>[];
      for (final key in await _store.keys()) {
        final raw = await _store.get(key);
        if (raw != null && raw['synced'] != true) {
          pending.add(ScanHistory.fromJson(_scanMapOf(raw)));
        }
      }
      pending.sort((a, b) => a.scanTime.compareTo(b.scanTime));
      return Success(pending);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read pending scans: $error'));
    }
  }

  @override
  Future<Result<void>> markSynced(String key) async {
    try {
      final raw = await _store.get(key);
      if (raw == null) return const Success(null); // already gone
      raw['synced'] = true;
      await _store.put(key, raw);
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to mark scan synced: $error'));
    }
  }

  @override
  Future<Result<int>> length() async {
    try {
      return Success(await _store.length());
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read scan count: $error'));
    }
  }

  Future<List<ScanHistory>> _allScans() async {
    final values = await _store.values();
    return values
        .map((raw) => ScanHistory.fromJson(_scanMapOf(raw)))
        .toList();
  }

  static Map<String, dynamic> _scanMapOf(Map<String, dynamic> raw) {
    final scan = raw['scan'];
    if (scan is! Map) {
      throw const FormatException('Malformed scan entry: missing "scan" map');
    }
    return Map<String, dynamic>.from(scan);
  }

  /// Enforces [maxEntries] by dropping the oldest scans.
  Future<void> _trimToCapacity() async {
    final current = await _store.length();
    if (current <= maxEntries) return;

    final all = await _allScans();
    all.sort((a, b) => a.scanTime.compareTo(b.scanTime)); // oldest first
    final overflow = all.length - maxEntries;
    for (final scan in all.take(overflow)) {
      await _store.delete(_keyOf(scan));
    }
  }
}
