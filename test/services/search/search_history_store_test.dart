import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/services/cache/key_value_store.dart';
import 'package:scout_analysis/services/search/search_history_store.dart';

class _MemoryStore implements KeyValueStore<Map<String, dynamic>> {
  final Map<String, Map<String, dynamic>> _data = {};

  @override
  Future<void> clear() async => _data.clear();

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, dynamic>?> get(String key) async => _data[key];

  @override
  Future<List<String>> keys() async => _data.keys.toList();

  @override
  Future<int> length() async => _data.length;

  @override
  Future<void> put(String key, Map<String, dynamic> value) async {
    _data[key] = Map<String, dynamic>.from(value);
  }

  @override
  Future<List<Map<String, dynamic>>> values() async =>
      _data.values.map(Map<String, dynamic>.from).toList();
}

void main() {
  late _MemoryStore store;
  late SearchHistoryStore history;

  setUp(() {
    store = _MemoryStore();
    history = SearchHistoryStore(settings: store, maxEntries: 3);
  });

  test('starts empty', () async {
    final result = await history.recent();
    expect(result, isA<Success<List<String>>>());
    expect((result as Success<List<String>>).value, isEmpty);
  });

  test('prepends newest terms and de-duplicates case-insensitively', () async {
    await history.add('Maggi');
    await history.add('biscuit');
    await history.add('MAGGI');

    final result = await history.recent();
    expect((result as Success<List<String>>).value, ['MAGGI', 'biscuit']);
  });

  test('caps retained entries', () async {
    await history.add('a');
    await history.add('b');
    await history.add('c');
    await history.add('d');

    final result = await history.recent();
    expect((result as Success<List<String>>).value, ['d', 'c', 'b']);
  });

  test('ignores blank terms', () async {
    await history.add('   ');
    final result = await history.recent();
    expect((result as Success<List<String>>).value, isEmpty);
  });
}
