import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/dio_config.dart';
import '../../core/network/dio_providers.dart';
import '../../domain/repositories/product_data_provider.dart';
import 'spoonacular_provider.dart';

/// Purpose-built Dio client for Spoonacular.
///
/// A chain link, so it uses the short [DioConfig.chainLinkTimeout] and inherits
/// the shared retry/error/JSON pipeline.
final spoonacularDioClientProvider = Provider<DioClient>((ref) {
  final base = ref.watch(dioConfigProvider);
  return createDioClientFromConfig(
    base.copyWith(
      baseUrl: SpoonacularProvider.baseUrl,
      connectTimeout: DioConfig.chainLinkTimeout,
      receiveTimeout: DioConfig.chainLinkTimeout,
      sendTimeout: DioConfig.chainLinkTimeout,
    ),
  );
});

/// Provides Spoonacular's [ProductDataProvider] when a key is configured.
///
/// Reads `SPOONACULAR_API_KEY` from `.env` via [AppConfig]; returns null when
/// absent so the lookup chain can skip this provider without code changes.
final spoonacularProductDataProvider = Provider<ProductDataProvider?>((ref) {
  final key = AppConfig.instance.spoonacularApiKey.trim();
  if (key.isEmpty) return null;
  return SpoonacularProvider(
    ref.watch(spoonacularDioClientProvider).dio,
    apiKey: key,
    // Chain link: fail fast on this source, don't burn retry backoff per link.
    noRetry: true,
  );
});
