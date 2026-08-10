import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firestore/firestore_product_repository.dart';
import '../../data/repositories/firestore/product_repository.dart';
import '../cache/offline_cache_providers.dart';
import '../firebase/firestore/firestore_providers.dart';
import '../open_food_facts/open_food_facts_providers.dart';
import 'product_lookup_service.dart';

/// Provides the Firestore-backed [ProductRepository] for `products/{barcode}`.
///
/// Override in tests with a fake repository.
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return FirestoreProductRepository(
    ref.watch(productsCollectionProvider),
  );
});

/// Provides the [ProductLookupService] orchestrating the offline-first
/// barcode pipeline (device cache → Firestore → Open Food Facts).
///
/// Wires the Firestore repository, the Open Food Facts provider, and the
/// on-device cache. Consuming code never imports vendor SDKs directly
/// (vendor-wrapper rule, ADR-15). Override in tests with a fake service.
final productLookupServiceProvider = Provider<ProductLookupService>((ref) {
  return ProductLookupService(
    productRepository: ref.watch(productRepositoryProvider),
    productDataProvider: ref.watch(productDataProvider),
    localCache: ref.watch(localProductCacheRepositoryProvider),
  );
});