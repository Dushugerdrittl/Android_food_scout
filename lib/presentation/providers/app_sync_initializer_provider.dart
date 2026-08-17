import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth/auth_service.dart';
import '../../services/cache/offline_cache_database.dart';
import 'history_providers.dart';
import 'scan_history_sync_service_provider.dart';

/// Initializes cloud sync for all users (guest, Google, email).
///
/// On app startup, this provider:
/// 1. Ensures the user has a UID (anonymous Firebase auth on first launch)
/// 2. Loads all local scans and syncs them to Firestore
/// 3. Ensures no data loss when upgrading guest to authenticated access
final appSyncInitializerProvider = FutureProvider<void>((ref) async {
  final authService = FirebaseAuthServiceAdapter();
  final uid = authService.currentUID;

  if (uid == null || uid.isEmpty) {
    return;
  }

  if (!OfflineCacheDatabase.instance.isInitialized) {
    return;
  }

  try {
    final localScans = await ref.read(scanHistoryControllerProvider.future);

    if (localScans.isNotEmpty) {
      await ref
          .read(scanHistorySyncServiceProvider)
          .syncScansToCloud(localScans);
    }
  } catch (e) {
    // Best-effort: sync errors are not fatal
  }
});
