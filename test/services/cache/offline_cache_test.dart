import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/cached_product.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/models/user_choice.dart';
import 'package:scout_analysis/services/cache/key_value_store.dart';
import 'package:scout_analysis/services/cache/legacy_scan_migration_service.dart';
import 'package:scout_analysis/services/cache/local_product_cache_repository.dart';
import 'package:scout_analysis/services/cache/offline_cache_database.dart';
import 'package:scout_analysis/services/cache/product_cache_policy.dart';
import 'package:scout_analysis/services/cache/scan_store.dart';
import 'package:scout_analysis/services/cache/user_choice_store.dart';

/// In-memory [KeyValueStore] fake — no Hive/plugins required.
class InMemoryKeyValueStore implements KeyValueStore<Map<String, dynamic>> {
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

Product _product(String barcode) => Product(
  barcode: barcode,
  name: 'Test Product',
  nutrition: const Nutrition(calories: 200, protein: 4),
);

ScanHistory _scan(DateTime at) => ScanHistory(
  userId: '',
  barcode: '8901058000818',
  scanTime: at,
  productName: 'Maggi 2 Minute Noodles Masala',
);

void main() {
  group('HiveLocalProductCacheRepository', () {
    late InMemoryKeyValueStore store;
    late ProductCachePolicy policy;
    late HiveLocalProductCacheRepository repository;

    final now = DateTime.utc(2026, 8, 6, 12);
    var clock = now;

    setUp(() {
      store = InMemoryKeyValueStore();
      policy = ProductCachePolicy(now: () => clock);
      repository = HiveLocalProductCacheRepository(
        store: store,
        policy: policy,
      );
    });

    CachedProduct entry(String barcode, {DateTime? cachedAt}) =>
        CachedProduct(product: _product(barcode), cachedAt: cachedAt ?? now);

    test('returns null for an unknown barcode', () async {
      final result = await repository.getCached('8901058000818');
      expect(result, isA<Success<CachedProduct?>>());
      expect((result as Success<CachedProduct?>).value, isNull);
    });

    test('round-trips a fresh cached product', () async {
      await repository.cacheProduct(entry('8901058000818'));

      final result = await repository.getCached('8901058000818');
      final cached = (result as Success<CachedProduct?>).value;

      expect(cached?.product.barcode, '8901058000818');
      expect(cached?.product.name, 'Test Product');
      expect(cached?.cachedAt, now);
    });

    test('treats a stale entry as a miss and lazily evicts it', () async {
      final old = now.subtract(const Duration(days: 31));
      await repository.cacheProduct(entry('8901058000818', cachedAt: old));

      final result = await repository.getCached('8901058000818');
      expect((result as Success<CachedProduct?>).value, isNull);
      expect(await store.length(), 0); // lazily evicted on read
    });

    test('evicts a specific barcode', () async {
      await repository.cacheProduct(entry('8901058000818'));
      await repository.evict('8901058000818');
      expect(await store.length(), 0);
    });

    test('evictStale removes only expired entries', () async {
      final old = now.subtract(const Duration(days: 31));
      await repository.cacheProduct(entry('8901058000818', cachedAt: now));
      await repository.cacheProduct(entry('8901058000819', cachedAt: old));

      final result = await repository.evictStale();
      expect((result as Success<int>).value, 1);
      expect(await store.length(), 1);
      expect(await store.get('8901058000818'), isNotNull);
    });

    test('bounds the cache to maxEntries, evicting the oldest first', () async {
      final bounded = HiveLocalProductCacheRepository(
        store: store,
        policy: policy,
        maxEntries: 2,
      );
      await bounded.cacheProduct(entry('8901058000818', cachedAt: now));
      await bounded.cacheProduct(
        entry('8901058000819', cachedAt: now.add(const Duration(minutes: 1))),
      );
      await bounded.cacheProduct(
        entry('8901058000820', cachedAt: now.add(const Duration(minutes: 2))),
      );

      expect(await store.length(), 2);
      expect(await store.get('8901058000818'), isNull); // oldest evicted
      expect(await store.get('8901058000820'), isNotNull); // newest kept
    });

    test('rejects an empty barcode on read', () async {
      final result = await repository.getCached('   ');
      expect(result, isA<Failure<CachedProduct?>>());
      expect(
        (result as Failure<CachedProduct?>).error,
        isA<ValidationFailure>(),
      );
    });

    test('searchCached matches name, brand, category, and ingredients '
        'case-insensitively', () async {
      await repository.cacheProduct(entry('8901058000818')); // 'Test Product'
      await repository.cacheProduct(
        CachedProduct(
          product: const Product(
            barcode: '8901058000819',
            name: 'Maggi 2 Minute Noodles Masala',
            brand: 'Nestlé Maggi',
            categories: ['Instant Noodles', 'Snacks'],
            ingredients: [
              Ingredient(id: 'noodles', name: 'Noodles'),
              Ingredient(id: 'spices', name: 'Spices'),
            ],
          ),
          cachedAt: now,
        ),
      );

      Future<List<String>> barcodes(String query) async =>
          ((await repository.searchCached(query)) as Success<List<Product>>)
              .value
              .map((p) => p.barcode)
              .toList();

      expect(await barcodes('maggi'), ['8901058000819']); // by name
      expect(await barcodes('NESTLÉ'), ['8901058000819']); // by brand, case
      expect(await barcodes('snacks'), ['8901058000819']); // by category
      expect(await barcodes('spices'), ['8901058000819']); // by ingredient
      expect(await barcodes('test'), ['8901058000818']); // by name
      expect(await barcodes('zzz'), isEmpty);
    });

    test('searchCached lazily evicts stale entries and skips them', () async {
      await repository.cacheProduct(
        entry(
          '8901058000818',
          cachedAt: now.subtract(const Duration(days: 31)),
        ),
      );
      await repository.cacheProduct(entry('8901058000819'));

      final result = await repository.searchCached('test');

      expect((result as Success<List<Product>>).value.map((p) => p.barcode), [
        '8901058000819',
      ]);
      expect(await store.get('8901058000818'), isNull); // lazily evicted
    });

    test('searchCached returns an empty list for a blank query', () async {
      await repository.cacheProduct(entry('8901058000818'));

      final result = await repository.searchCached('   ');

      expect((result as Success<List<Product>>).value, isEmpty);
      expect(await store.length(), 1); // nothing evicted
    });
  });

  group('HiveScanStore', () {
    late InMemoryKeyValueStore store;
    late HiveScanStore scanStore;

    setUp(() {
      store = InMemoryKeyValueStore();
      scanStore = HiveScanStore(store: store);
    });

    test('saves and returns scans most-recent-first', () async {
      final t1 = DateTime.utc(2026, 8, 6, 10);
      final t2 = DateTime.utc(2026, 8, 6, 11);
      await scanStore.save(_scan(t1));
      await scanStore.save(_scan(t2));

      final result = await scanStore.recent();
      final scans = (result as Success<List<ScanHistory>>).value;
      expect(scans.map((s) => s.scanTime), [t2, t1]);
    });

    test('decodes nested Hive maps with dynamic key types', () async {
      await store.put('legacy-scan', {
        'scan': {
          'userId': 'account-a',
          'barcode': '8901058000818',
          'scanTime': DateTime.utc(2026, 8, 6, 10).toIso8601String(),
          'healthScore': <dynamic, dynamic>{
            'overallScore': 72,
            'positives': <dynamic>['High fibre'],
            'warnings': <dynamic>[],
            'recommendations': <dynamic>[],
          },
        },
        'synced': true,
      });

      final result = await scanStore.recent(ownerUid: 'account-a');
      expect(result, isA<Success<List<ScanHistory>>>());
      final scans = (result as Success<List<ScanHistory>>).value;
      expect(scans, hasLength(1));
      expect(scans.single.healthScore?.overallScore, 72);
      expect(scans.single.healthScore?.positives, ['High fibre']);
      expect((await store.get('legacy-scan'))?['schemaVersion'], 1);
    });

    test(
      'skips malformed entries and reports only relevant diagnostics',
      () async {
        await store.put('corrupt-account-a', {
          'schemaVersion': 1,
          'scan': {
            'userId': 'account-a',
            'barcode': 123,
            'scanTime': DateTime.utc(2026, 8, 6, 10).toIso8601String(),
          },
          'synced': true,
        });
        await store.put('corrupt-account-b', {
          'schemaVersion': 1,
          'scan': {'userId': 'account-b', 'barcode': 456},
          'synced': true,
        });
        await scanStore.save(
          _scan(DateTime.utc(2026, 8, 6, 11)).copyWith(userId: 'account-a'),
        );

        final recent = await scanStore.recent(ownerUid: 'account-a');
        expect((recent as Success<List<ScanHistory>>).value, hasLength(1));
        final pending = await scanStore.pendingSync(ownerUid: 'account-a');
        expect((pending as Success<List<ScanHistory>>).value, hasLength(1));

        final diagnostics = await scanStore.diagnostics(ownerUid: 'account-a');
        final counts = (diagnostics as Success<ScanStoreDiagnostics>).value;
        expect(counts.accountOwnedCount, 1);
        expect(counts.legacyUnownedCount, 0);
        expect(counts.unreadableCount, 1);

        final otherAccount = await scanStore.diagnostics(ownerUid: 'account-b');
        expect(
          (otherAccount as Success<ScanStoreDiagnostics>).value.unreadableCount,
          1,
        );
      },
    );

    test('caps recent at the requested limit', () async {
      for (var i = 0; i < 5; i++) {
        await scanStore.save(_scan(DateTime.utc(2026, 8, 6, i)));
      }

      final result = await scanStore.recent(limit: 3);
      expect((result as Success<List<ScanHistory>>).value, hasLength(3));
    });

    test(
      'pendingSync returns only unsynced scans; markSynced drains them',
      () async {
        final keyOne =
            (await scanStore.save(_scan(DateTime.utc(2026, 8, 6, 10)))
                    as Success<String>)
                .value;
        await scanStore.save(_scan(DateTime.utc(2026, 8, 6, 11)));

        final pending =
            (await scanStore.pendingSync() as Success<List<ScanHistory>>).value;
        expect(pending, hasLength(2));

        await scanStore.markSynced(keyOne);

        final after =
            (await scanStore.pendingSync() as Success<List<ScanHistory>>).value;
        expect(after, hasLength(1));
        expect(after.single.scanTime, DateTime.utc(2026, 8, 6, 11));
      },
    );

    test(
      'owner filters keep another account and guest scans separate',
      () async {
        final time = DateTime.utc(2026, 8, 6, 10);
        await scanStore.save(_scan(time).copyWith(userId: 'account-a'));
        await scanStore.save(
          _scan(
            time.add(const Duration(minutes: 1)),
          ).copyWith(userId: 'account-b'),
        );
        await scanStore.save(_scan(time.add(const Duration(minutes: 2))));

        final recent =
            (await scanStore.recent(ownerUid: 'account-a', includeUnowned: true)
                    as Success<List<ScanHistory>>)
                .value;
        final pending =
            (await scanStore.pendingSync(ownerUid: 'account-a')
                    as Success<List<ScanHistory>>)
                .value;

        expect(recent.map((scan) => scan.userId), ['', 'account-a']);
        expect(pending.map((scan) => scan.userId), ['account-a']);
      },
    );

    test('migrates only unowned scans to the confirmed account', () async {
      final legacyScan = _scan(DateTime.utc(2026, 8, 6, 10));
      final guestScan = _scan(
        DateTime.utc(2026, 8, 6, 11),
      ).copyWith(userId: 'local-guest');
      await scanStore.save(legacyScan);
      await scanStore.save(guestScan);
      final migration = LegacyScanMigrationService(scanStore);

      final preview = await migration.findUnownedScans('google-account');
      expect(preview, isA<Success<List<ScanHistory>>>());
      expect((preview as Success<List<ScanHistory>>).value, [legacyScan]);

      final result = await migration.migrateUnownedScans('google-account');
      expect(result, isA<Success<int>>());
      expect((result as Success<int>).value, 1);

      final accountScans =
          (await scanStore.recent(ownerUid: 'google-account')
                  as Success<List<ScanHistory>>)
              .value;
      final guestScans =
          (await scanStore.recent(ownerUid: 'local-guest')
                  as Success<List<ScanHistory>>)
              .value;
      expect(accountScans.single.userId, 'google-account');
      expect(guestScans, [guestScan]);
      expect(
        (await migration.findUnownedScans('google-account')
                as Success<List<ScanHistory>>)
            .value,
        isEmpty,
      );
    });

    test('marks a missing key as a no-op success', () async {
      final result = await scanStore.markSynced('does-not-exist');
      expect(result, isA<Success<void>>());
    });

    group('HiveUserChoiceStore', () {
      late HiveUserChoiceStore choiceStore;

      setUp(() {
        choiceStore = HiveUserChoiceStore(store: InMemoryKeyValueStore());
      });

      test('isolates choices and sync acknowledgements by owner', () async {
        final time = DateTime.utc(2026, 8, 6, 10);
        UserChoice choice(String owner) => UserChoice(
          id: 'same-choice-id',
          productName: owner,
          score: 80,
          riskLevel: 'low',
          scannedAt: time,
        );
        await choiceStore.save(choice('account-a'), ownerUid: 'account-a');
        await choiceStore.save(choice('account-b'), ownerUid: 'account-b');
        await choiceStore.save(choice('guest'));

        final accountA =
            (await choiceStore.recent(ownerUid: 'account-a')
                    as Success<List<UserChoice>>)
                .value;
        final pendingA =
            (await choiceStore.pendingSync(ownerUid: 'account-a')
                    as Success<List<UserChoice>>)
                .value;

        expect(accountA.map((choice) => choice.productName), ['account-a']);
        expect(pendingA, hasLength(1));

        await choiceStore.markSynced('same-choice-id', ownerUid: 'account-a');
        expect(
          (await choiceStore.pendingSync(ownerUid: 'account-a')
                  as Success<List<UserChoice>>)
              .value,
          isEmpty,
        );
        expect(
          (await choiceStore.pendingSync(ownerUid: 'account-b')
                  as Success<List<UserChoice>>)
              .value,
          hasLength(1),
        );
      });
    });

    test('bounds the box, dropping the oldest scans', () async {
      final bounded = HiveScanStore(store: store, maxEntries: 2);
      await bounded.save(_scan(DateTime.utc(2026, 8, 6, 10)));
      await bounded.save(_scan(DateTime.utc(2026, 8, 6, 11)));
      await bounded.save(_scan(DateTime.utc(2026, 8, 6, 12)));

      final result = await bounded.recent();
      final scans = (result as Success<List<ScanHistory>>).value;
      expect(scans, hasLength(2));
      expect(scans.first.scanTime, DateTime.utc(2026, 8, 6, 12));
    });
  });

  group('OfflineCacheDatabase (real Hive)', () {
    late Directory tempDir;
    late OfflineCacheDatabase database;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('food_scout_cache_test');
      database = OfflineCacheDatabase(
        hiveInit: () async {
          Hive.init(tempDir.path);
        },
      );
      await database.initialize();
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    });

    test('opens every declared box', () {
      expect(database.isInitialized, isTrue);
      expect(database.products.isOpen, isTrue);
      expect(database.scans.isOpen, isTrue);
      expect(database.settings.isOpen, isTrue);
    });

    test('initialize is idempotent', () async {
      await database.initialize(); // must not throw or reopen boxes
      expect(database.isInitialized, isTrue);
      expect(database.products.isOpen, isTrue);
    });

    test('boxes persist maps', () async {
      await database.products.put('8901058000818', {'name': 'Maggi'});
      final value = database.products.get('8901058000818') as Map;
      expect(value['name'], 'Maggi');
    });
  });
}
