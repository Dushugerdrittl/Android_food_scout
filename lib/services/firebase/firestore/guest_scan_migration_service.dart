import 'package:cloud_functions/cloud_functions.dart' hide Result;

import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import '../../cache/offline_cache_database.dart';
import '../../cache/scan_store.dart';

abstract interface class GuestScanMigrationOperations {
  Future<Result<void>> prepare({
    required String sourceUid,
    required bool cloudBacked,
  });

  Future<Result<int>> complete({required String targetUid});
}

class GuestScanMigrationService implements GuestScanMigrationOperations {
  GuestScanMigrationService({
    required this.functions,
    required this.database,
    required this.scanStoreFactory,
    this.maxBatchesPerRun = 50,
  });

  static const _sourceUidKey = 'guest_scan_migration_source_uid';
  static const _targetUidKey = 'guest_scan_migration_target_uid';
  static const _ticketKey = 'guest_scan_migration_ticket';

  final FirebaseFunctions functions;
  final OfflineCacheDatabase database;
  final ScanStore Function() scanStoreFactory;
  final int maxBatchesPerRun;

  Future<Result<int>>? _completeInFlight;

  @override
  Future<Result<void>> prepare({
    required String sourceUid,
    required bool cloudBacked,
  }) async {
    final databaseResult = _requireDatabase();
    if (databaseResult case Failure(:final error)) return Failure(error);
    if (sourceUid.isEmpty) {
      return const Failure(
        ValidationFailure('A guest UID is required to migrate scan history.'),
      );
    }

    try {
      final settings = database.settings;
      final existingSource = settings.get(_sourceUidKey) as String?;
      final existingTicket = settings.get(_ticketKey) as String?;
      if (existingSource != null && existingSource != sourceUid) {
        return const Failure(
          AuthFailure(
            'A previous guest-history migration is still pending. Sign in to '
            'the account that started it before starting another migration.',
          ),
        );
      }

      var ticket = existingTicket;
      if (cloudBacked && ticket == null) {
        final response = await functions
            .httpsCallable('beginGuestScanMigration')
            .call();
        final data = response.data;
        if (data is! Map || data['ticket'] is! String) {
          return const Failure(
            AuthFailure('The migration service returned an invalid ticket.'),
          );
        }
        ticket = data['ticket'] as String;
      }

      await settings.put(_sourceUidKey, sourceUid);
      if (ticket != null) {
        await settings.put(_ticketKey, ticket);
      } else {
        await settings.delete(_ticketKey);
      }
      await settings.delete(_targetUidKey);
      return const Success(null);
    } on FirebaseFunctionsException catch (error) {
      return Failure(
        AuthFailure(
          'Could not prepare guest scan migration: '
          '${error.message ?? error.code}',
        ),
      );
    } on Object catch (error) {
      return Failure(
        AuthFailure('Could not prepare guest scan migration: $error'),
      );
    }
  }

  @override
  Future<Result<int>> complete({required String targetUid}) {
    final inFlight = _completeInFlight;
    if (inFlight != null) return inFlight;

    late final Future<Result<int>> attempt;
    attempt = _complete(targetUid).whenComplete(() {
      if (identical(_completeInFlight, attempt)) {
        _completeInFlight = null;
      }
    });
    _completeInFlight = attempt;
    return attempt;
  }

  Future<Result<int>> _complete(String targetUid) async {
    final databaseResult = _requireDatabase();
    if (databaseResult case Failure(:final error)) return Failure(error);
    if (targetUid.isEmpty) {
      return const Failure(
        ValidationFailure('A destination account UID is required.'),
      );
    }

    try {
      final settings = database.settings;
      final sourceUid = settings.get(_sourceUidKey) as String?;
      if (sourceUid == null) return const Success(0);
      if (sourceUid == targetUid) {
        return const Failure(
          ValidationFailure('Guest and destination account UIDs must differ.'),
        );
      }

      final claimedTargetUid = settings.get(_targetUidKey) as String?;
      if (claimedTargetUid != null && claimedTargetUid != targetUid) {
        return const Failure(
          AuthFailure(
            'Guest history is already being migrated to a different account.',
          ),
        );
      }
      await settings.put(_targetUidKey, targetUid);

      final localMigration = await _migrateLocalScans(sourceUid, targetUid);
      var migratedCount = 0;
      switch (localMigration) {
        case Failure(:final error):
          return Failure(error);
        case Success(:final value):
          migratedCount = value;
      }

      final ticket = settings.get(_ticketKey) as String?;
      if (ticket != null) {
        var done = false;
        for (var batch = 0; batch < maxBatchesPerRun; batch++) {
          final response = await functions
              .httpsCallable('migrateGuestScanBatch')
              .call(<String, Object?>{'ticket': ticket});
          final data = response.data;
          if (data is! Map || data['done'] is! bool) {
            return const Failure(
              AuthFailure(
                'The migration service returned an invalid response.',
              ),
            );
          }
          final copied = data['copied'];
          if (copied is! int) {
            return const Failure(
              AuthFailure('The migration service returned an invalid scan count.'),
            );
          }
          migratedCount += copied;
          done = data['done'] as bool;
          if (done) break;
        }
        if (!done) {
          return const Failure(
            AuthFailure(
              'Guest history migration is still in progress. Keep this account '
              'signed in and try again when online.',
            ),
          );
        }
      }

      await settings.delete(_ticketKey);
      await settings.delete(_sourceUidKey);
      await settings.delete(_targetUidKey);
      return Success(migratedCount);
    } on FirebaseFunctionsException catch (error) {
      return Failure(
        AuthFailure(
          'Guest history could not be fully migrated yet: '
          '${error.message ?? error.code}',
        ),
      );
    } on Object catch (error) {
      return Failure(
        AuthFailure('Guest history could not be fully migrated: $error'),
      );
    }
  }

  Future<Result<int>> _migrateLocalScans(
    String sourceUid,
    String targetUid,
  ) async {
    final store = scanStoreFactory();
    final scansResult = await store.recent(limit: 0, ownerUid: sourceUid);
    switch (scansResult) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        var migrated = 0;
        for (final scan in value) {
          final saveResult = await store.save(scan.copyWith(userId: targetUid));
          switch (saveResult) {
            case Failure(:final error):
              return Failure(
                CacheFailure(
                  'Migrated $migrated of ${value.length} local guest scans; '
                  'the rest are queued for retry: ${error.message}',
                ),
              );
            case Success():
              migrated++;
          }
        }
        return Success(migrated);
    }
  }

  Result<void> _requireDatabase() {
    if (!database.isInitialized) {
      return const Failure(
        CacheFailure('Local storage is not ready for scan migration.'),
      );
    }
    return const Success(null);
  }
}
