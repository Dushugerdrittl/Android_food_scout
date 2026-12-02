import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'key_value_store.dart';
import 'local_product_cache_repository.dart';
import 'offline_cache_database.dart';
import 'product_cache_policy.dart';
import 'product_cache_providers.dart';
import 'scan_store.dart';
import 'user_choice_store.dart';

/// The app's shared offline-cache database.

/// The app's shared offline-cache database.
///
/// Boxes are opened during splash bootstrap ([OfflineCacheDatabase.initialize]);
/// store providers below are only read after navigation, so initialization is
/// guaranteed by the time any repository touches a box.
final offlineCacheDatabaseProvider = Provider<OfflineCacheDatabase>(
  (ref) => OfflineCacheDatabase.instance,
);

/// Products box (EAN-13 → `CachedProduct` JSON map).
final productsStoreProvider = Provider<KeyValueStore<Map<String, dynamic>>>(
  (ref) => HiveKeyValueStore(ref.watch(offlineCacheDatabaseProvider).products),
);

/// Scans box (scan key → `ScanHistory` JSON map + sync flag).
final scansStoreProvider = Provider<KeyValueStore<Map<String, dynamic>>>(
  (ref) => HiveKeyValueStore(ref.watch(offlineCacheDatabaseProvider).scans),
);

/// Favorites box (barcode → `true`).
final favoritesStoreProvider = Provider<KeyValueStore<Map<String, dynamic>>>(
  (ref) => HiveKeyValueStore(ref.watch(offlineCacheDatabaseProvider).favorites),
);

/// User choices box (choice ID → `UserChoice` JSON map).
final userChoicesStoreProvider = Provider<KeyValueStore<Map<String, dynamic>>>(
  (ref) => HiveKeyValueStore(ref.watch(offlineCacheDatabaseProvider).userChoices),
);

/// Settings box (key → JSON map).
final settingsStoreProvider = Provider<KeyValueStore<Map<String, dynamic>>>(
  (ref) => HiveKeyValueStore(ref.watch(offlineCacheDatabaseProvider).settings),
);

/// On-device product-lookup cache: bounded, 30-day TTL via [ProductCachePolicy].
final localProductCacheRepositoryProvider =
    Provider<LocalProductCacheRepository>((ref) {
  return HiveLocalProductCacheRepository(
    store: ref.watch(productsStoreProvider),
    policy: ref.watch(productCachePolicyProvider),
  );
});

/// Offline-first user-choice store (outbox pattern for cloud sync).
final userChoiceStoreProvider = Provider<UserChoiceStore>((ref) {
  return HiveUserChoiceStore(store: ref.watch(userChoicesStoreProvider));
});

/// Offline-first scan-history store (outbox pattern for cloud sync).
final scanStoreProvider = Provider<ScanStore>((ref) {
  return HiveScanStore(store: ref.watch(scansStoreProvider));
});
