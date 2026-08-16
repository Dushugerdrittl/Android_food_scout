import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firestore/firestore_product_repository.dart';
import '../../data/repositories/firestore/product_repository.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../cache/offline_cache_providers.dart';
import '../firebase/firestore/firestore_providers.dart';
import '../open_food_facts/open_food_facts_providers.dart';
import '../spoonacular/spoonacular_providers.dart';
import '../upc_item_db/upc_item_db_providers.dart';
import 'chained_product_data_provider.dart';
import 'product_lookup_service.dart';
import 'circuit_breaker_provider.dart';

/// Provides the Firestore-backed [ProductRepository] for `products/{barcode}`.
///
/// Override in tests with a fake repository.
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return FirestoreProductRepository(
    ref.watch(productsCollectionProvider),
  );
});

/// Provides the [ProductDataProvider] used for barcode lookups and text
/// search — a fallback chain across every configured source:
///
/// 1. Open Food Facts (keyless, richest — nutrition + ingredients)
/// 2. Spoonacular (optional; keyed via `.env` `SPOONACULAR_API_KEY`)
/// 3. UPCItemDB (keyless, name/brand/image only — last resort)
///
/// Each link is wrapped in a [CircuitBreakerProvider] so repeated
/// failures trip the circuit and the chain fails fast to the next
/// provider instead of hammering a dead service.
///
/// The first provider that resolves a barcode wins; a miss falls through to
/// the next source. Providers without a key are skipped automatically, so the
/// app works with just Open Food Facts + UPCItemDB out of the box.
final productDataProvider = Provider<ProductDataProvider>((ref) {
  final offBreaker = CircuitBreakerProvider(
    delegate: ref.watch(openFoodFactsProductDataProvider),
    name: 'OpenFoodFacts',
  );
  final upcItemDb = ref.watch(upcItemDbProductDataProvider);
  final upcBreaker = CircuitBreakerProvider(
    delegate: upcItemDb,
    name: 'UPCItemDB',
  );
  // Reuse the same breaker instances across `chain` and `bestEffort` so
  // identity checks in ChainedProductDataProvider resolve correctly.
  final chain = <ProductDataProvider>[offBreaker, upcBreaker];
  final bestEffort = <ProductDataProvider>{upcBreaker};
  final spoonacular = ref.watch(spoonacularProductDataProvider);
  if (spoonacular != null) {
    final spoonBreaker = CircuitBreakerProvider(
      delegate: spoonacular,
      name: 'Spoonacular',
    );
    // Spoonacular sits between OFF and UPCItemDB: richer than the thin
    // UPCItemDB record, yet still an OFF-derived fallback.
    chain.insert(1, spoonBreaker);
    bestEffort.add(spoonBreaker);
  }
  // Open Food Facts is the authoritative source; the fallbacks are
  // best-effort — their errors never replace a clean "not found".
  return ChainedProductDataProvider(chain, bestEffort: bestEffort);
});

/// Provides the [ProductLookupService] orchestrating the offline-first
/// barcode pipeline (device cache → Firestore → provider chain).
///
/// Wires the Firestore repository, the product provider chain, and the
/// on-device cache. Consuming code never imports vendor SDKs directly
/// (vendor-wrapper rule, ADR-15). Override in tests with a fake service.
final productLookupServiceProvider = Provider<ProductLookupService>((ref) {
  return ProductLookupService(
    productRepository: ref.watch(productRepositoryProvider),
    productDataProvider: ref.watch(productDataProvider),
    localCache: ref.watch(localProductCacheRepositoryProvider),
  );
});