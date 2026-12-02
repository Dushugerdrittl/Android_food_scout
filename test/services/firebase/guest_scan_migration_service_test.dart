import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/services/cache/offline_cache_database.dart';
import 'package:scout_analysis/services/cache/key_value_store.dart';
import 'package:scout_analysis/services/cache/scan_store.dart';
import 'package:scout_analysis/services/firebase/firestore/guest_scan_migration_service.dart';

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

void main() {
  test(
    'local guest scans migrate to the confirmed destination account',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'food_scout_scan_migration',
      );
      final database = OfflineCacheDatabase(
        hiveInit: () async => Hive.init(tempDir.path),
      );
      await database.initialize();

      try {
        final scanStore = HiveScanStore(
          store: HiveKeyValueStore(database.scans),
        );
        final saved = await scanStore.save(
          ScanHistory(
            userId: 'local-guest-uid',
            barcode: '1234567890123',
            scanTime: DateTime.utc(2026, 1, 2),
          ),
        );
        expect(saved, isA<Success<String>>());

        final migration = GuestScanMigrationService(
          functions: _MockFirebaseFunctions(),
          database: database,
          scanStoreFactory: () => scanStore,
        );
        final prepared = await migration.prepare(
          sourceUid: 'local-guest-uid',
          cloudBacked: false,
        );
        expect(prepared, isA<Success<void>>());

        final result = await migration.complete(targetUid: 'account-uid');

        expect(result, isA<Success<int>>());
        final destinationScans = await scanStore.recent(
          limit: 0,
          ownerUid: 'account-uid',
        );
        expect(
          (destinationScans as Success<List<ScanHistory>>).value.single.userId,
          'account-uid',
        );
        final sourceScans = await scanStore.recent(
          limit: 0,
          ownerUid: 'local-guest-uid',
        );
        expect((sourceScans as Success<List<ScanHistory>>).value, isEmpty);
      } finally {
        await Hive.deleteFromDisk();
        await tempDir.delete(recursive: true);
      }
    },
  );
}
