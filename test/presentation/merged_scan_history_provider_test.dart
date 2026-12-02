import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/domain/entities/auth_user.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/presentation/providers/auth_providers.dart';
import 'package:scout_analysis/presentation/providers/merged_scan_history_provider.dart';
import 'package:scout_analysis/presentation/providers/scan_history_sync_service_provider.dart';
import 'package:scout_analysis/services/cache/offline_cache_providers.dart';
import 'package:scout_analysis/services/cache/scan_store.dart';
import 'package:scout_analysis/services/firebase/firestore/scan_history_sync_service.dart';
import 'package:scout_analysis/shared/enums/auth_provider.dart';

void main() {
  test(
    'keeps locally cached scans visible when the cloud stream fails',
    () async {
      final scan = ScanHistory(
        userId: 'user-1',
        barcode: '123',
        scanTime: DateTime.utc(2026, 8, 4),
      );
      final cachedHistory = Completer<void>();
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(
                uid: 'user-1',
                provider: AuthProvider.email,
                hasCloudIdentity: true,
              ),
            ),
          ),
          scanHistorySyncServiceProvider.overrideWithValue(
            _FakeScanHistorySyncService(
              Stream.error(const FirestoreFailure('offline')),
            ),
          ),
          scanStoreProvider.overrideWithValue(
            _FakeScanStore([
              const Success(<ScanHistory>[]),
              Success([scan]),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authStateProvider.future);
      final subscription = container.listen(mergedScanHistoryProvider, (
        _,
        next,
      ) {
        if (next.valueOrNull?.contains(scan) ?? false) {
          if (!cachedHistory.isCompleted) cachedHistory.complete();
        }
      });
      addTearDown(subscription.close);

      await cachedHistory.future.timeout(const Duration(seconds: 1));
      expect(container.read(mergedScanHistoryProvider).valueOrNull, [scan]);
    },
  );

  test('loads cloud scans when reading the local cache fails', () async {
    final scan = ScanHistory(
      userId: 'user-1',
      barcode: '123',
      scanTime: DateTime.utc(2026, 8, 4),
    );
    final cloudHistory = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream.value(
            const AuthUser(
              uid: 'user-1',
              provider: AuthProvider.email,
              hasCloudIdentity: true,
            ),
          ),
        ),
        scanHistorySyncServiceProvider.overrideWithValue(
          _FakeScanHistorySyncService(Stream.value(Success([scan]))),
        ),
        scanStoreProvider.overrideWithValue(
          _FakeScanStore([
            const Failure(CacheFailure('Hive read failed')),
            const Failure(CacheFailure('Hive read failed')),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authStateProvider.future);
    final subscription = container.listen(mergedScanHistoryProvider, (_, next) {
      if (next.valueOrNull?.contains(scan) ?? false) {
        if (!cloudHistory.isCompleted) cloudHistory.complete();
      }
    });
    addTearDown(subscription.close);

    await cloudHistory.future.timeout(const Duration(seconds: 1));
    expect(container.read(mergedScanHistoryProvider).valueOrNull, [scan]);
  });
}

class _FakeScanHistorySyncService implements ScanHistorySyncService {
  _FakeScanHistorySyncService(this._scans);

  final Stream<Result<List<ScanHistory>>> _scans;

  @override
  Stream<Result<List<ScanHistory>>> watchUserScans() => _scans;

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeScanStore implements ScanStore {
  _FakeScanStore(this.readResults);

  final List<Result<List<ScanHistory>>> readResults;
  var _readCount = 0;

  @override
  Future<Result<List<ScanHistory>>> recent({
    int limit = 100,
    String? ownerUid,
    bool includeUnowned = false,
  }) async {
    final index = _readCount < readResults.length
        ? _readCount
        : readResults.length - 1;
    _readCount++;
    return readResults[index];
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
