import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import '../../services/cache/legacy_scan_migration_service.dart';
import '../../services/cache/offline_cache_providers.dart';
import '../../services/cache/scan_store.dart';

final legacyScanMigrationServiceProvider = Provider<LegacyScanMigrationService>(
  (ref) => LegacyScanMigrationService(ref.read(scanStoreProvider)),
);

final legacyUnownedScansProvider =
    FutureProvider.family<List<ScanHistory>, String>((ref, ownerUid) async {
      final result = await ref
          .read(legacyScanMigrationServiceProvider)
          .findUnownedScans(ownerUid);
      return switch (result) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };
    });

final scanStoreDiagnosticsProvider =
    FutureProvider.family<ScanStoreDiagnostics, String>((ref, ownerUid) async {
      final result = await ref
          .read(scanStoreProvider)
          .diagnostics(ownerUid: ownerUid);
      return switch (result) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };
    });
