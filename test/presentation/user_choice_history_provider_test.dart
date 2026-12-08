import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/user_choice.dart';
import 'package:scout_analysis/presentation/providers/auth_providers.dart';
import 'package:scout_analysis/presentation/providers/user_choice_history_provider.dart';
import 'package:scout_analysis/services/cache/offline_cache_providers.dart';
import 'package:scout_analysis/services/cache/user_choice_store.dart';

class _MemoryUserChoiceStore implements UserChoiceStore {
  final saved = <UserChoice>[];
  final owners = <String>[];

  @override
  Future<Result<String>> save(UserChoice choice, {String ownerUid = ''}) async {
    saved.add(choice);
    owners.add(ownerUid);
    return Success(choice.id);
  }

  @override
  Future<Result<List<UserChoice>>> recent({
    int limit = 100,
    String? ownerUid,
    bool includeUnowned = false,
  }) async => Success(saved);

  @override
  Future<Result<List<UserChoice>>> pendingSync({String? ownerUid}) async =>
      Success(saved);

  @override
  Future<Result<void>> markSynced(String key, {String ownerUid = ''}) async =>
      const Success(null);

  @override
  Future<Result<int>> length() async => Success(saved.length);

  @override
  Future<Result<void>> clear() async {
    saved.clear();
    return const Success(null);
  }
}

class _FakeUserChoiceHistoryNotifier extends UserChoiceHistoryNotifier {
  @override
  Future<List<UserChoice>> build() async => const [];
}

void main() {
  test('saves explicit food logs offline with nutrition snapshot', () async {
    final store = _MemoryUserChoiceStore();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        userChoiceStoreProvider.overrideWithValue(store),
        userChoiceHistoryProvider.overrideWith(
          _FakeUserChoiceHistoryNotifier.new,
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(userChoiceHistoryProvider.future);

    await container
        .read(userChoiceHistoryProvider.notifier)
        .recordFoodConsumed(
          product: const Product(
            barcode: '123',
            name: 'Snack',
            nutrition: Nutrition(calories: 400),
          ),
          grams: 50,
        );

    expect(store.saved, hasLength(1));
    expect(store.saved.single.consumedAt, isNotNull);
    expect(store.saved.single.consumedGrams, 50);
    expect(store.saved.single.nutrition?.calories, 400);
    expect(store.saved.single.score, isNull);
    expect(store.owners.single, isEmpty);
  });

  test('rejects invalid logged amounts before writing', () async {
    final store = _MemoryUserChoiceStore();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        userChoiceStoreProvider.overrideWithValue(store),
        userChoiceHistoryProvider.overrideWith(
          _FakeUserChoiceHistoryNotifier.new,
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(userChoiceHistoryProvider.future);

    await expectLater(
      container
          .read(userChoiceHistoryProvider.notifier)
          .recordFoodConsumed(
            product: const Product(barcode: '123', name: 'Snack'),
            grams: 0,
          ),
      throwsArgumentError,
    );
    expect(store.saved, isEmpty);
  });
}
