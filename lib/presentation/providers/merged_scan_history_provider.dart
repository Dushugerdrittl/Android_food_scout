import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import '../providers/auth_providers.dart';
import 'scan_history_sync_service_provider.dart';

/// Loads scan history from Firebase for authenticated users.
///
/// For authenticated users: fetches from Firebase.
/// For guest users: returns empty (local scans come from scanHistoryControllerProvider).
final mergedScanHistoryProvider =
    FutureProvider<List<ScanHistory>>((ref) async {
  final authState = ref.watch(authStateProvider);
  final user = authState.valueOrNull;

  if (user == null || user.isAnonymous) {
    return [];
  }

  final cloudResult = await ref
      .read(scanHistorySyncServiceProvider)
      .getUserScans();

  return switch (cloudResult) {
    Success(:final value) => value,
    Failure() => <ScanHistory>[],
  };
});
