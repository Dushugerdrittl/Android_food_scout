import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'user_preferences_provider.dart';

/// Favorites are part of the account-scoped, offline-first user preferences.
final favoritesProvider = Provider<AsyncValue<List<String>>>(
  (ref) => ref.watch(userPreferencesProvider).whenData(
    (preferences) => preferences.favorites,
  ),
);

/// Whether [barcode] is currently favorited.
final isFavoriteProvider = Provider.family<bool, String>((ref, barcode) {
  return ref.watch(favoritesProvider).valueOrNull?.contains(barcode) ?? false;
});

/// Toggles the favorite state of [barcode].
Future<void> toggleFavorite(WidgetRef ref, String barcode) =>
    ref.read(userPreferencesProvider.notifier).toggleFavorite(barcode);
