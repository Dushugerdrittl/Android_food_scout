import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import '../../services/cache/offline_cache_providers.dart';
import 'auth_providers.dart';

/// Drives the offline-first scan history: loads the most-recent scans from the
/// on-device Hive store, records new scans, and clears local history.
///
/// `build()` re-reads Hive whenever the provider is invalidated (after a new
/// scan or a clear), so every screen watching this provider stays in sync.
final scanHistoryControllerProvider =
    AsyncNotifierProvider<ScanHistoryController, List<ScanHistory>>(
  ScanHistoryController.new,
);

class ScanHistoryController extends AsyncNotifier<List<ScanHistory>> {
  @override
  Future<List<ScanHistory>> build() async {
    final user = ref.watch(authStateProvider).valueOrNull;
    final result = await ref.watch(scanStoreProvider).recent(
      limit: 100,
      ownerUid: user?.uid ?? '',
      includeUnowned: user?.hasCloudIdentity != true,
    );
    return switch (result) {
      Success(:final value) => value,
      Failure(:final error) => throw error,
    };
  }

  /// Records a scan offline-first and refreshes the list.
  Future<void> record(ScanHistory scan) async {
    await ref.read(scanStoreProvider).save(scan);
    ref.invalidateSelf();
  }

  /// Wipes the local scan history and refreshes the list.
  Future<void> clear() async {
    await ref.read(scansStoreProvider).clear();
    ref.invalidateSelf();
  }
}
