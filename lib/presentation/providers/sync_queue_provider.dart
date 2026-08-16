import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import '../../services/cache/offline_cache_providers.dart';
import '../providers/auth_providers.dart';
import 'scan_history_sync_service_provider.dart';

/// Sync queue state.
enum SyncQueueStatus { idle, syncing, error }

/// Background sync queue: retries unsynced scans when connectivity is
/// available.
///
/// Watches `connectivity_plus` and the auth state. Whenever the device is
/// online and the user has a UID, pending scans are uploaded to Firestore
/// one-by-one. Failures are swallowed so the queue survives app restarts;
/// the next online session retries automatically.
class SyncQueueService extends StateNotifier<SyncQueueStatus> {
  SyncQueueService(this._ref) : super(SyncQueueStatus.idle) {
    _subscription = Connectivity().onConnectivityChanged.listen((_) => _process());
  }

  final Ref _ref;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  /// Triggers a sync pass immediately.
  Future<void> syncNow() => _process();

  Future<void> _process() async {
    if (state == SyncQueueStatus.syncing) return;

    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final authService = _ref.read(authenticationServiceProvider);
    final uid = authService.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    final scanStore = _ref.read(scanStoreProvider);
    final syncService = _ref.read(scanHistorySyncServiceProvider);

    final pendingResult = await scanStore.pendingSync();
    final pending = switch (pendingResult) {
      Success(:final value) => value,
      Failure() => <ScanHistory>[],
    };
    if (pending.isEmpty) return;

    state = SyncQueueStatus.syncing;
    try {
      for (final scan in pending) {
        final result = await syncService.recordScan(scan);
        if (result is Success) {
          await scanStore.markSynced(scan.scanTime.toUtc().microsecondsSinceEpoch.toString());
        }
      }
    } catch (_) {
      // Swallow: next online session retries.
    } finally {
      state = SyncQueueStatus.idle;
    }
  }
}

final syncQueueServiceProvider =
    StateNotifierProvider<SyncQueueService, SyncQueueStatus>(
  SyncQueueService.new,
);
