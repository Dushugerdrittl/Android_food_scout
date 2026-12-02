import 'package:flutter/foundation.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import 'key_value_store.dart';

class ScanStoreDiagnostics {
  const ScanStoreDiagnostics({
    required this.accountOwnedCount,
    required this.legacyUnownedCount,
    required this.unreadableCount,
  });

  final int accountOwnedCount;
  final int legacyUnownedCount;
  final int unreadableCount;
}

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
  Future<Result<List<ScanHistory>>> recent({
    int limit = 100,
    String? ownerUid,
    bool includeUnowned = false,
  });

  /// Scans not yet synced to the cloud (oldest first).
  Future<Result<List<ScanHistory>>> pendingSync({String? ownerUid});

  /// Marks the local scan [key] as synced after a successful cloud write.
  Future<Result<void>> markSynced(String key);

  /// Number of locally stored scans.
  Future<Result<int>> length();

  /// Counts readable and unreadable scans for an account and legacy records.
  Future<Result<ScanStoreDiagnostics>> diagnostics({
    required String ownerUid,
  });
}

/// Hive-backed [ScanStore].
///
/// Each entry stores `schemaVersion`, `scan` JSON, and its sync status.
/// The box is bounded to [maxEntries] — oldest scans are dropped first.
class HiveScanStore implements ScanStore {
  HiveScanStore({required this._store, this.maxEntries = _defaultMaxEntries});

  static const int _entrySchemaVersion = 1;
  static const int _defaultMaxEntries = 500;

  /// Hard cap on locally stored scans; oldest entries are dropped beyond this.
  final int maxEntries;

  final KeyValueStore<Map<String, dynamic>> _store;
  final Set<String> _reportedUnreadableKeys = {};

  static String _keyOf(ScanHistory scan) =>
      scan.scanTime.toUtc().microsecondsSinceEpoch.toString();

  @override
  Future<Result<String>> save(ScanHistory scan) async {
    try {
      final key = _keyOf(scan);
      await _store.put(key, {
        'schemaVersion': _entrySchemaVersion,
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
  Future<Result<List<ScanHistory>>> recent({
    int limit = 100,
    String? ownerUid,
    bool includeUnowned = false,
  }) async {
    try {
      final all = await _allScans();
      final owned = ownerUid == null
          ? all
          : all
                .where(
                  (scan) =>
                      scan.userId == ownerUid ||
                      (includeUnowned && scan.userId.isEmpty),
                )
                .toList();
      owned.sort((a, b) => b.scanTime.compareTo(a.scanTime));
      final capped = limit <= 0 ? owned : owned.take(limit).toList();
      return Success(capped);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read scan history: $error'));
    }
  }

  @override
  Future<Result<List<ScanHistory>>> pendingSync({String? ownerUid}) async {
    try {
      final pending = <ScanHistory>[];
      for (final key in await _store.keys()) {
        final raw = await _store.get(key);
        if (raw != null && raw['synced'] != true) {
          final scan = await _decodeScan(key, raw);
          if (scan != null && (ownerUid == null || scan.userId == ownerUid)) {
            pending.add(scan);
          }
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

  @override
  Future<Result<ScanStoreDiagnostics>> diagnostics({
    required String ownerUid,
  }) async {
    if (ownerUid.isEmpty) {
      return const Failure(
        ValidationFailure('Account UID is required for scan diagnostics.'),
      );
    }

    try {
      var accountOwnedCount = 0;
      var legacyUnownedCount = 0;
      var unreadableCount = 0;
      for (final key in await _store.keys()) {
        final raw = await _store.get(key);
        if (raw == null) continue;

        final rawOwnerUid = _ownerUidOf(raw);
        if (rawOwnerUid != ownerUid && rawOwnerUid != '') continue;

        final scan = await _decodeScan(key, raw);
        if (scan == null) {
          unreadableCount++;
        } else if (scan.userId == ownerUid) {
          accountOwnedCount++;
        } else if (scan.userId.isEmpty) {
          legacyUnownedCount++;
        }
      }

      return Success(
        ScanStoreDiagnostics(
          accountOwnedCount: accountOwnedCount,
          legacyUnownedCount: legacyUnownedCount,
          unreadableCount: unreadableCount,
        ),
      );
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to inspect scan history: $error'));
    }
  }

  Future<List<ScanHistory>> _allScans() async {
    final scans = <ScanHistory>[];
    for (final key in await _store.keys()) {
      final raw = await _store.get(key);
      if (raw == null) continue;
      final scan = await _decodeScan(key, raw);
      if (scan != null) scans.add(scan);
    }
    return scans;
  }

  Future<ScanHistory?> _decodeScan(
    String key,
    Map<String, dynamic> raw,
  ) async {
    late final ScanHistory scan;
    late final int schemaVersion;
    try {
      final rawVersion = raw['schemaVersion'];
      if (rawVersion != null && rawVersion is! int) {
        throw const FormatException('Invalid scan entry schema version');
      }
      schemaVersion = rawVersion as int? ?? 0;
      if (schemaVersion > _entrySchemaVersion) {
        throw FormatException(
          'Unsupported scan entry schema version: $schemaVersion',
        );
      }
      scan = ScanHistory.fromJson(_scanMapOf(raw));
    } on Object catch (error) {
      if (_reportedUnreadableKeys.add(key)) {
        debugPrint('Skipping unreadable local scan $key: $error');
      }
      return null;
    }

    if (schemaVersion < _entrySchemaVersion) {
      await _store.put(key, {
        ...raw,
        'schemaVersion': _entrySchemaVersion,
        'scan': scan.toJson(),
      });
    }
    return scan;
  }

  static Map<String, dynamic> _scanMapOf(Map<String, dynamic> raw) {
    final scan = raw['scan'];
    if (scan is! Map) {
      throw const FormatException('Malformed scan entry: missing "scan" map');
    }
    return _normalizeJsonMap(scan);
  }

  static String? _ownerUidOf(Map<String, dynamic> raw) {
    final scan = raw['scan'];
    if (scan is! Map) return null;
    final ownerUid = scan['userId'];
    return ownerUid is String ? ownerUid : null;
  }

  static Map<String, dynamic> _normalizeJsonMap(Map value) {
    final normalized = <String, dynamic>{};
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String) {
        throw const FormatException('Scan JSON map keys must be strings');
      }
      normalized[key] = _normalizeJsonValue(entry.value);
    }
    return normalized;
  }

  static dynamic _normalizeJsonValue(Object? value) {
    if (value is Map) return _normalizeJsonMap(value);
    if (value is List) {
      return value.map(_normalizeJsonValue).toList();
    }
    return value;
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
