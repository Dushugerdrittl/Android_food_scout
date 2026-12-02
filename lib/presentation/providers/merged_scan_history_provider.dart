import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import '../../services/cache/offline_cache_providers.dart';
import '../../services/cache/scan_store.dart';
import '../../services/firebase/firestore/scan_history_sync_service.dart';
import '../providers/auth_providers.dart';
import 'scan_history_sync_service_provider.dart';

/// Streams this account's cloud scans, overlaid with its local cache.
///
/// The service stream keeps every screen current when scans arrive from another
/// device. Cached scans remain visible when cloud history is unavailable.
final mergedScanHistoryProvider = StreamProvider<List<ScanHistory>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || !user.hasCloudIdentity) {
    return Stream.value(const <ScanHistory>[]);
  }

  final syncService = ref.read(scanHistorySyncServiceProvider);
  final scanStore = ref.read(scanStoreProvider);

  return _watchMergedScans(
    syncService: syncService,
    scanStore: scanStore,
    ownerUid: user.uid,
  );
});

Stream<List<ScanHistory>> _watchMergedScans({
  required ScanHistorySyncService syncService,
  required ScanStore scanStore,
  required String ownerUid,
}) async* {
  Future<Result<List<ScanHistory>>> readLocalScans() {
    return scanStore.recent(limit: 100, ownerUid: ownerUid);
  }

  List<ScanHistory> localScansOrEmpty(Result<List<ScanHistory>> result) {
    return switch (result) {
      Success(:final value) => value,
      Failure(:final error) => _logLocalFailure(error),
    };
  }

  final initialLocal = localScansOrEmpty(await readLocalScans());
  yield initialLocal;

  try {
    await for (final cloudResult in syncService.watchUserScans()) {
      final cloudScans = switch (cloudResult) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };
      final cachedScans = localScansOrEmpty(await readLocalScans());
      yield _mergeScans(cloudScans, cachedScans);
    }
  } on Object catch (error, stackTrace) {
    final cachedScans = localScansOrEmpty(await readLocalScans());
    final reason = error is AppFailure ? error.message : error;
    debugPrint(
      'Cloud scan history read failed; cached scans: '
      '${cachedScans.length}; reason: $reason',
    );
    if (cachedScans.isEmpty) {
      Error.throwWithStackTrace(error, stackTrace);
    }
    yield cachedScans;
  }
}

List<ScanHistory> _logLocalFailure(AppFailure error) {
  debugPrint('Local scan cache read failed: ${error.message}');
  return const <ScanHistory>[];
}

List<ScanHistory> _mergeScans(
  List<ScanHistory> cloudScans,
  List<ScanHistory> localScans,
) {
  final merged = <String, ScanHistory>{
    for (final scan in cloudScans) _mergeKey(scan): scan,
    for (final scan in localScans) _mergeKey(scan): scan,
  };
  return merged.values.toList()
    ..sort((a, b) => b.scanTime.compareTo(a.scanTime));
}

String _mergeKey(ScanHistory scan) =>
    '${scan.barcode}|${scan.scanTime.toUtc().microsecondsSinceEpoch}';
