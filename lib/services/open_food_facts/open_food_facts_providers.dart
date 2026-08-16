import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/dio_config.dart';
import '../../core/network/dio_providers.dart';
import '../../domain/repositories/product_data_provider.dart';
import 'open_food_facts_provider.dart';

/// Purpose-built Dio client for Open Food Facts.
///
/// Derived from the shared config via [createDioClientFromConfig], inheriting
/// the app-wide retry/error/JSON pipeline. As a chain link it uses the short
/// [DioConfig.chainLinkTimeout] so a dead OFF fails fast and the fallback
/// chain moves on. Overridable in tests.
final openFoodFactsDioClientProvider = Provider<DioClient>((ref) {
  final base = ref.watch(dioConfigProvider);
  return createDioClientFromConfig(
    base.copyWith(
      baseUrl: OpenFoodFactsProvider.baseUrl,
      connectTimeout: DioConfig.chainLinkTimeout,
      receiveTimeout: DioConfig.chainLinkTimeout,
      sendTimeout: DioConfig.chainLinkTimeout,
    ),
  );
});

/// Provides the [ProductDataProvider] backed by Open Food Facts alone.
///
/// This is the primary (richest) link in the product-lookup fallback chain —
/// the chain itself is assembled in `product_lookup_providers.dart`.
/// Presentation and repository code consume the chain via `productDataProvider`
/// and never import `open_food_facts_provider.dart` directly
/// (vendor-wrapper rule).
final openFoodFactsProductDataProvider = Provider<ProductDataProvider>((ref) {
  return OpenFoodFactsProvider(
    ref.watch(openFoodFactsDioClientProvider).dio,
    // Chain link: fail fast on this source, don't burn retry backoff per link.
    noRetry: true,
  );
});
