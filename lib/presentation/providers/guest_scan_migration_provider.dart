import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/cache/offline_cache_providers.dart';
import '../../services/firebase/firestore/guest_scan_migration_service.dart';

final guestScanMigrationServiceProvider = Provider<GuestScanMigrationService>((
  ref,
) {
  return GuestScanMigrationService(
    functions: FirebaseFunctions.instanceFor(region: 'us-central1'),
    database: ref.watch(offlineCacheDatabaseProvider),
    scanStoreFactory: () => ref.read(scanStoreProvider),
  );
});
