import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/dio_providers.dart';
import '../../domain/repositories/product_data_provider.dart';
import 'open_food_facts_provider.dart';

/// Purpose-built Dio client for Open Food Facts.
///
/// Derived from the shared config via [createDioClientFromConfig], inheriting
/// the app-wide retry/error/JSON pipeline. Overridable in tests.
final openFoodFactsDioClientProvider = Provider<DioClient>((ref) {
  final base = ref.watch(dioConfigProvider);
  return createDioClientFromConfig(
    base.copyWith(
      baseUrl: OpenFoodFactsProvider.baseUrl,
    ),
  );
});

/// Provides the [ProductDataProvider] backed by Open Food Facts.
///
/// Presentation and repository code consume this provider — they never import
/// `open_food_facts_provider.dart` directly (vendor-wrapper rule).
final productDataProvider = Provider<ProductDataProvider>((ref) {
  return OpenFoodFactsProvider(ref.watch(openFoodFactsDioClientProvider).dio);
});