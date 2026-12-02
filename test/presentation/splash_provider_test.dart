import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/presentation/providers/splash_provider.dart';

void main() {
  test('splash bootstrap initializes storage without starting authentication', () async {
    var storageInitialized = false;
    final container = ProviderContainer(
      overrides: [
        splashStorageInitializationProvider.overrideWithValue(() async {
          storageInitialized = true;
        }),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(splashBootstrapProvider)()
        .timeout(const Duration(seconds: 3));

    expect(storageInitialized, isTrue);
  });
}
