import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../cache/key_value_store.dart';

/// Persists the user's recent search terms so the search tab can offer quick
/// re-searches across app launches.
///
/// Backed by the app's shared Hive settings box (via [KeyValueStore]) with a
/// single key holding an ordered list. Newest-first, bounded to [maxEntries],
/// de-duplicated case-insensitively. Stale/unreadable entries are tolerated —
/// persistence is best-effort, never fatal to the search flow.
class SearchHistoryStore {
  const SearchHistoryStore({required this._settings, this.maxEntries = 8});

  static const String _key = 'recent_searches';

  final KeyValueStore<Map<String, dynamic>> _settings;

  /// Hard cap on retained recent searches (oldest dropped beyond this).
  final int maxEntries;

  /// Returns the most-recent-first search terms, or an empty list when none
  /// exist or the box is unavailable.
  Future<Result<List<String>>> recent() async {
    try {
      final raw = await _settings.get(_key);
      final list = raw?['searches'];
      return Success(
        list is List ? list.whereType<String>().toList() : const <String>[],
      );
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to read recent searches: $error'));
    }
  }

  /// Adds [term] to the top of the list (de-duplicated, capped). Idempotent.
  Future<Result<void>> add(String term) async {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return const Success(null);
    try {
      final current = switch (await recent()) {
        Success(:final value) => value,
        Failure() => const <String>[],
      };
      final updated = <String>[
        trimmed,
        ...current.where((t) => t.toLowerCase() != trimmed.toLowerCase()),
      ].take(maxEntries).toList();
      await _settings.put(_key, {'searches': updated});
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to save recent search: $error'));
    }
  }

  /// Clears all saved searches.
  Future<Result<void>> clear() async {
    try {
      await _settings.put(_key, {'searches': <String>[]});
      return const Success(null);
    } on Object catch (error) {
      return Failure(CacheFailure('Failed to clear recent searches: $error'));
    }
  }
}
