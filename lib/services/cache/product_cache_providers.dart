import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firestore/product_cache_repository.dart';
import '../../models/cached_product.dart';
import '../firebase/firestore/converters/product_cache_converter.dart';
import '../firebase/firestore/firestore_paths.dart';
import '../firebase/firestore/firestore_providers.dart';
import '../firebase/firestore/firestore_service.dart';
import 'product_cache_policy.dart';

/// Typed `product_cache` collection (lookup snapshots keyed by EAN-13).
final productCacheCollectionProvider =
    Provider<FirestoreCollection<CachedProduct>>(
  (ref) => ref.watch(firestoreServiceProvider).collection(
        FirestorePaths.productCache,
        const ProductCacheConverter(),
      ),
);

/// Defines cache freshness: 30-day TTL with the real clock.
final productCachePolicyProvider = Provider<ProductCachePolicy>(
  (ref) => const ProductCachePolicy(),
);

/// Provides the Firestore-backed [ProductCacheRepository].
final productCacheRepositoryProvider = Provider<ProductCacheRepository>(
  (ref) => FirestoreProductCacheRepository(
    ref.watch(productCacheCollectionProvider),
  ),
);