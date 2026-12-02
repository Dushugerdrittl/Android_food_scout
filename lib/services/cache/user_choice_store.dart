import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../models/user_choice.dart';
import 'key_value_store.dart';

/// Contract for the on-device user choice store.
///
/// Choices are written locally first (offline-first) with a `synced` flag;
/// [pendingSync] exposes entries the cloud-sync layer has not yet uploaded
/// (outbox pattern). Entries are keyed by owner UID and choice `id`.
abstract interface class UserChoiceStore {
  /// Persists [choice] locally. Returns its local key (the choice ID).
  Future<Result<String>> save(UserChoice choice, {String ownerUid = ''});

  /// Most-recent-first choices, capped at [limit].
  Future<Result<List<UserChoice>>> recent({
    int limit = 100,
    String? ownerUid,
    bool includeUnowned = false,
  });

  /// Choices not yet synced to the cloud (oldest first).
  Future<Result<List<UserChoice>>> pendingSync({String? ownerUid});

  /// Marks the local choice [key] as synced after a successful cloud write.
  Future<Result<void>> markSynced(String key, {String ownerUid = ''});

  /// Number of locally stored choices.
  Future<Result<int>> length();

  /// Clears all locally stored choices.
  Future<Result<void>> clear();
}

/// Hive-backed [UserChoiceStore].
///
/// Each entry is a map: `{'choice': <UserChoice JSON>, 'synced': <bool>}`.
class HiveUserChoiceStore implements UserChoiceStore {
  HiveUserChoiceStore({required this._store, this.maxEntries = _defaultMaxEntries});

  static const int _defaultMaxEntries = 500;

  final int maxEntries;
  final KeyValueStore<Map<String, dynamic>> _store;

  static String _keyOf(UserChoice choice, String ownerUid) =>
      _storageKey(choice.id, ownerUid);

  @override
  Future<Result<String>> save(
    UserChoice choice, {
    String ownerUid = '',
  }) async {
    try {
      final key = _keyOf(choice, ownerUid);
      await _store.put(key, {
        'choice': choice.toJson(),
        'ownerUid': ownerUid,
        'synced': false,
      });
      await _trimToCapacity();
      return Success(key);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to save choice offline: $error'));
    }
  }

  @override
  Future<Result<List<UserChoice>>> recent({
    int limit = 100,
    String? ownerUid,
    bool includeUnowned = false,
  }) async {
    try {
      final entries = await _allEntries();
      final all = entries
          .where(
            (entry) =>
                ownerUid == null ||
                entry.ownerUid == ownerUid ||
                (includeUnowned && entry.ownerUid.isEmpty),
          )
          .map((entry) => entry.choice)
          .toList();
      all.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
      final capped = limit <= 0 ? all : all.take(limit).toList();
      return Success(capped);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read choice history: $error'));
    }
  }

  @override
  Future<Result<List<UserChoice>>> pendingSync({String? ownerUid}) async {
    try {
      final pending = <UserChoice>[];
      for (final key in await _store.keys()) {
        final raw = await _store.get(key);
        if (raw != null &&
            raw['synced'] != true &&
            (ownerUid == null || _ownerUidOf(raw) == ownerUid)) {
          pending.add(UserChoice.fromJson(_choiceMapOf(raw)));
        }
      }
      pending.sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
      return Success(pending);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read pending choices: $error'));
    }
  }

  @override
  Future<Result<void>> markSynced(
    String key, {
    String ownerUid = '',
  }) async {
    try {
      final storageKey = _storageKey(key, ownerUid);
      final raw = await _store.get(storageKey);
      if (raw == null) return const Success(null);
      raw['synced'] = true;
      await _store.put(storageKey, raw);
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to mark choice synced: $error'));
    }
  }

  @override
  Future<Result<int>> length() async {
    try {
      return Success(await _store.length());
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read choice count: $error'));
    }
  }

  @override
  Future<Result<void>> clear() async {
    try {
      await _store.clear();
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to clear choices: $error'));
    }
  }

  Future<List<({String ownerUid, UserChoice choice})>> _allEntries() async {
    final entries = <({String ownerUid, UserChoice choice})>[];
    for (final raw in await _store.values()) {
      entries.add((
        ownerUid: _ownerUidOf(raw),
        choice: UserChoice.fromJson(_choiceMapOf(raw)),
      ));
    }
    return entries;
  }

  static String _storageKey(String id, String ownerUid) =>
      ownerUid.isEmpty ? id : '$ownerUid::$id';

  static String _ownerUidOf(Map<String, dynamic> raw) =>
      raw['ownerUid'] as String? ?? '';

  static Map<String, dynamic> _choiceMapOf(Map<String, dynamic> raw) {
    final choice = raw['choice'];
    if (choice is! Map) {
      throw const FormatException('Malformed choice entry: missing "choice" map');
    }
    return Map<String, dynamic>.from(choice);
  }

  Future<void> _trimToCapacity() async {
    final current = await _store.length();
    if (current <= maxEntries) return;

    final all = await _allEntries();
    all.sort((a, b) => a.choice.scannedAt.compareTo(b.choice.scannedAt));
    final overflow = all.length - maxEntries;
    for (final entry in all.take(overflow)) {
      await _store.delete(_keyOf(entry.choice, entry.ownerUid));
    }
  }
}