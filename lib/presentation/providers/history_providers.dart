import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/health_score.dart';
import '../../models/scan_history.dart';
import '../../services/cache/offline_cache_providers.dart';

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
    final result = await ref.watch(scanStoreProvider).recent(limit: 100);
    return switch (result) {
      Success(:final value) => value,
      Failure() => const <ScanHistory>[],
    };
  }

  /// Records a scan offline-first and refreshes the list.
  ///
  /// [healthScore] is the assessment computed at scan time, stored alongside
  /// the scan so history renders without re-looking-up the product.
  Future<void> record({
    required String barcode,
    String? productName,
    String? image,
    HealthScore? healthScore,
  }) async {
    final scan = ScanHistory(
      barcode: barcode,
      scanTime: DateTime.now().toUtc(),
      productName: productName,
      image: image,
      healthScore: healthScore,
    );
    await ref.read(scanStoreProvider).save(scan);
    ref.invalidateSelf();
  }

  /// Wipes the local scan history and refreshes the list.
  Future<void> clear() async {
    await ref.read(scansStoreProvider).clear();
    ref.invalidateSelf();
  }
}
