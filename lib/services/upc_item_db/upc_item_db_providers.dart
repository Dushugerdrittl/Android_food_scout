import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/dio_config.dart';
import '../../core/network/dio_providers.dart';
import '../../domain/repositories/product_data_provider.dart';
import 'upc_item_db_provider.dart';

/// Purpose-built Dio client for UPCItemDB (keyless trial endpoint).
///
/// A chain link, so it uses the short [DioConfig.chainLinkTimeout] and inherits
/// the shared retry/error/JSON pipeline.
final upcItemDbDioClientProvider = Provider<DioClient>((ref) {
  final base = ref.watch(dioConfigProvider);
  return createDioClientFromConfig(
    base.copyWith(
      baseUrl: UpcItemDbProvider.baseUrl,
      connectTimeout: DioConfig.chainLinkTimeout,
      receiveTimeout: DioConfig.chainLinkTimeout,
      sendTimeout: DioConfig.chainLinkTimeout,
    ),
  );
});

/// Provides the [ProductDataProvider] backed by UPCItemDB — name/brand/image
/// only, no nutrition. Wired into the product-lookup fallback chain.
final upcItemDbProductDataProvider = Provider<ProductDataProvider>((ref) {
  return UpcItemDbProvider(
    ref.watch(upcItemDbDioClientProvider).dio,
    // Chain link: fail fast on this source, don't burn retry backoff per link.
    noRetry: true,
  );
});
