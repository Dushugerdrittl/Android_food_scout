import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import '../../models/user_choice.dart';
import '../providers/auth_providers.dart';
import '../providers/choice_history_service_provider.dart';
import '../providers/history_providers.dart';
import '../providers/merged_scan_history_provider.dart';
import '../providers/user_choice_history_provider.dart';

/// Fetches user choices from Firestore for authenticated users.
final userChoiceHistoryCloudProvider =
    FutureProvider<List<UserChoice>>((ref) async {
  final authState = ref.watch(authStateProvider);
  final user = authState.valueOrNull;

  if (user == null || user.isAnonymous) {
    return [];
  }

  final result = await ref.read(choiceHistoryServiceProvider).getUserChoices();
  return switch (result) {
    Success(:final value) => value,
    Failure() => <UserChoice>[],
  };
});

/// Auth-aware scan history: cloud for authenticated users, local Hive for guests.
final authAwareScanHistoryProvider =
    Provider<AsyncValue<List<ScanHistory>>>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.valueOrNull;
  final isAuthenticated = user != null && !user.isAnonymous;

  if (isAuthenticated) {
    return ref.watch(mergedScanHistoryProvider);
  }
  return ref.watch(scanHistoryControllerProvider);
});

/// Auth-aware user choice history: cloud for authenticated users, in-memory for guests.
final authAwareUserChoiceProvider =
    Provider<AsyncValue<List<UserChoice>>>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.valueOrNull;
  final isAuthenticated = user != null && !user.isAnonymous;

  if (isAuthenticated) {
    return ref.watch(userChoiceHistoryCloudProvider);
  }
  return AsyncData(ref.watch(userChoiceHistoryProvider));
});