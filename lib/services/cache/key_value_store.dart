import 'package:hive/hive.dart';

/// Minimal async key-value surface used by the offline-cache layer.
///
/// Production is backed by a Hive [Box] via [HiveKeyValueStore]; tests inject
/// an in-memory fake. Values are JSON-shaped `Map<String, dynamic>` documents
/// (Freezed `toJson` output) so no custom Hive TypeAdapter is required.
abstract interface class KeyValueStore<T> {
  /// Reads the value for [key], or `null` when absent.
  Future<T?> get(String key);

  /// Writes [value] under [key], replacing any existing value.
  Future<void> put(String key, T value);

  /// Removes [key]. No-op when absent.
  Future<void> delete(String key);

  /// All stored values, in unspecified order.
  Future<List<T>> values();

  /// All stored keys.
  Future<List<String>> keys();

  /// Number of entries.
  Future<int> length();

  /// Removes every entry.
  Future<void> clear();
}

/// Hive-backed [KeyValueStore].
///
/// Values are stored as maps — a Hive built-in type — so a raw [Box] suffices
/// and nested Freezed maps serialize recursively without a TypeAdapter.
class HiveKeyValueStore implements KeyValueStore<Map<String, dynamic>> {
  HiveKeyValueStore(this._box);

  final Box _box;

  @override
  Future<Map<String, dynamic>?> get(String key) async {
    final value = _box.get(key);
    if (value == null) return null;
    return Map<String, dynamic>.from(value as Map);
  }

  @override
  Future<void> put(String key, Map<String, dynamic> value) async {
    await _box.put(key, value);
  }

  @override
  Future<void> delete(String key) async {
    await _box.delete(key);
  }

  @override
  Future<List<Map<String, dynamic>>> values() async => _box.values
      .map((value) => Map<String, dynamic>.from(value as Map))
      .toList();

  @override
  Future<List<String>> keys() async =>
      _box.keys.map((key) => key.toString()).toList();

  @override
  Future<int> length() async => _box.length;

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}
