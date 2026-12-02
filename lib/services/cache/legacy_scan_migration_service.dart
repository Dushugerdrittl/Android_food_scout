import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../models/scan_history.dart';
import 'scan_store.dart';

class LegacyScanMigrationService {
  const LegacyScanMigrationService(this._scanStore);

  final ScanStore _scanStore;

  Future<Result<List<ScanHistory>>> findUnownedScans(String ownerUid) async {
    if (ownerUid.isEmpty) {
      return const Failure(ValidationFailure('Account UID is required.'));
    }

    final result = await _scanStore.recent(
      limit: 0,
      ownerUid: ownerUid,
      includeUnowned: true,
    );
    return switch (result) {
      Success(:final value) => Success(
        value.where((scan) => scan.userId.isEmpty).toList(),
      ),
      Failure(:final error) => Failure(error),
    };
  }

  Future<Result<int>> migrateUnownedScans(String ownerUid) async {
    final result = await findUnownedScans(ownerUid);
    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        var migrated = 0;
        for (final scan in value) {
          final saveResult = await _scanStore.save(
            scan.copyWith(userId: ownerUid),
          );
          switch (saveResult) {
            case Failure(:final error):
              return Failure(
                CacheFailure(
                  'Imported $migrated of ${value.length} previous scans; '
                  'stopped after a local save failed: ${error.message}',
                ),
              );
            case Success():
              migrated++;
          }
        }
        return Success(migrated);
    }
  }
}
