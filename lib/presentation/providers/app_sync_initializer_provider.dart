import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';
import 'sync_queue_provider.dart';

/// Starts the owner-scoped outbox sync when a cloud identity is available.
final appSyncInitializerProvider = FutureProvider<void>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user?.hasCloudIdentity == true) {
    await Future<void>.delayed(Duration.zero);
    await ref.read(syncQueueServiceProvider.notifier).syncNow();
  }
});
