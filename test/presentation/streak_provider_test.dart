import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/presentation/providers/streak_provider.dart';
import 'package:scout_analysis/services/cache/offline_cache_database.dart';

void main() {
  test('streak counter remains usable before the offline cache initializes', () async {
    expect(OfflineCacheDatabase.instance.isInitialized, isFalse);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(streakEnabledProvider), isFalse);
    expect(container.read(streakProvider), 0);

    await container.read(streakProvider.notifier).increment();

    expect(container.read(streakProvider), 1);
  });
}
