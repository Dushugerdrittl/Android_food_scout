import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../services/cache/offline_cache_providers.dart';
import '../providers/auth_providers.dart';
import '../providers/history_providers.dart';
import '../providers/merged_scan_history_provider.dart';
import '../providers/user_choice_history_provider.dart';
import '../providers/user_preferences_provider.dart';
import 'choice_history_service_provider.dart';
import 'scan_history_sync_service_provider.dart';

/// Sync queue state.
enum SyncQueueStatus { idle, syncing, error }

/// Retries owner-scoped scan and choice outboxes when connectivity is available.
class SyncQueueService extends StateNotifier<SyncQueueStatus> {
  SyncQueueService(this._ref) : super(SyncQueueStatus.idle) {
    _subscription = Connectivity().onConnectivityChanged.listen(
      (_) => unawaited(_process()),
    );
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
    if (state == SyncQueueStatus.syncing || !mounted) return;
    if (!_ref.read(offlineCacheDatabaseProvider).isInitialized) return;

    state = SyncQueueStatus.syncing;
    var failed = false;
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none)) return;

      final user = _currentUser;
      if (user == null || !user.hasCloudIdentity || user.uid.isEmpty) return;
      final uid = user.uid;

      final scanStore = _ref.read(scanStoreProvider);
      final pendingScans = await scanStore.pendingSync(ownerUid: uid);
      switch (pendingScans) {
        case Failure():
          failed = true;
        case Success(:final value):
          final syncService = _ref.read(scanHistorySyncServiceProvider);
          for (final scan in value) {
            if (!_isCurrentCloudUser(uid)) break;
            final result = await syncService.recordScan(scan);
            if (result case Success()) {
              final marked = await scanStore.markSynced(
                scan.scanTime.toUtc().microsecondsSinceEpoch.toString(),
              );
              if (marked is Failure) failed = true;
            } else {
              failed = true;
            }
          }
      }

      final choiceStore = _ref.read(userChoiceStoreProvider);
      final pendingChoices = await choiceStore.pendingSync(ownerUid: uid);
      switch (pendingChoices) {
        case Failure():
          failed = true;
        case Success(:final value):
          final choiceService = _ref.read(choiceHistoryServiceProvider);
          for (final choice in value) {
            if (!_isCurrentCloudUser(uid)) break;
            final result = await choiceService.recordChoice(
              choice,
              ownerUid: uid,
            );
            if (result case Success()) {
              final marked = await choiceStore.markSynced(
                choice.id,
                ownerUid: uid,
              );
              if (marked is Failure) failed = true;
            } else {
              failed = true;
            }
          }
      }

      final preferencesResult = await _ref
          .read(userPreferencesProvider.notifier)
          .syncPending();
      if (preferencesResult is Failure) failed = true;

      _ref.invalidate(scanHistoryControllerProvider);
      _ref.invalidate(mergedScanHistoryProvider);
      _ref.invalidate(userChoiceHistoryProvider);
    } on Object catch (error, stackTrace) {
      failed = true;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'sync queue',
          context: ErrorDescription('while processing local sync outboxes'),
        ),
      );
    } finally {
      if (mounted) {
        state = failed ? SyncQueueStatus.error : SyncQueueStatus.idle;
      }
    }
  }

  bool _isCurrentCloudUser(String uid) {
    final user = _currentUser;
    return user?.hasCloudIdentity == true && user?.uid == uid;
  }

  AuthUser? get _currentUser => _ref.read(authStateProvider).valueOrNull;
}

final syncQueueServiceProvider =
    StateNotifierProvider<SyncQueueService, SyncQueueStatus>((ref) {
      final service = SyncQueueService(ref);
      ref.listen(authStateProvider, (previous, next) {
        if (next.valueOrNull?.hasCloudIdentity == true) {
          unawaited(service.syncNow());
        }
      });
      return service;
    });
