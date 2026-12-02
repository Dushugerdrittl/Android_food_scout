import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/scan_history.dart';
import '../../models/user_choice.dart';
import '../providers/auth_providers.dart';
import '../providers/history_providers.dart';
import '../providers/merged_scan_history_provider.dart';
import '../providers/user_choice_history_provider.dart';

/// Auth-aware scan history: cloud for authenticated users, local Hive for guests.
final authAwareScanHistoryProvider = Provider<AsyncValue<List<ScanHistory>>>((
  ref,
) {
  final authState = ref.watch(authStateProvider);
  final user = authState.valueOrNull;
  final hasCloudIdentity = user?.hasCloudIdentity == true;

  if (hasCloudIdentity) {
    return ref.watch(mergedScanHistoryProvider);
  }
  return ref.watch(scanHistoryControllerProvider);
});

/// Auth-aware user choice history: local Hive for guests (with cloud merge for auth users).
final authAwareUserChoiceProvider = Provider<AsyncValue<List<UserChoice>>>((
  ref,
) {
  // The userChoiceHistoryProvider now handles both local and cloud merging internally
  return ref.watch(userChoiceHistoryProvider);
});
