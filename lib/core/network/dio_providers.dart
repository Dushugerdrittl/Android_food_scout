import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';
import 'dio_config.dart';

/// Provides the app-wide default [DioClient].
///
/// Override in tests with a mocked/fake client or a client built from a
/// loopback server (Dio supports `HttpClientAdapter` injection). Feature code
/// reads `ref.read(dioClientProvider).dio` and never constructs raw `Dio`.
final dioClientProvider = Provider<DioClient>(
  (ref) => DioClient.instance,
);

/// Provides the default [Dio] instance (the singleton client's wired Dio).
///
/// For a purpose-built client per integration, construct
/// `DioClient.fromConfig(DioConfig(...)).dio` directly — no provider list
/// needed until concrete integrations are added.
final dioProvider = Provider<Dio>(
  (ref) => ref.watch(dioClientProvider).dio,
);

/// Provides the default [DioConfig] for constructing derived clients.
///
/// Combine with [createDioClientFromConfig] override in tests:
/// ```dart
/// final overridden = ProviderScope(
///   overrides: [dioConfigProvider.overrideWithValue(DioConfig(baseUrl: '…'))],
/// );
/// ```
final dioConfigProvider = Provider<DioConfig>(
  (ref) => DioConfig.fromAppConfig(
    baseUrl: '',
    enableLogging: false,
  ),
);

/// Convenience factory: builds a [DioClient] from a [DioConfig] inside a
/// provider — the reusable construction entry point for integrations.
DioClient createDioClientFromConfig(DioConfig config) =>
    DioClient.fromConfig(config);