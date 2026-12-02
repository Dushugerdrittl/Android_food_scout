import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/network_state.dart';
import '../../core/utils/debounce.dart';
import '../../core/utils/result.dart';
import '../../models/product.dart';
import '../../services/cache/offline_cache_providers.dart';
import '../../services/product_lookup/product_lookup_providers.dart';
import '../../services/search/search_history_store.dart';

/// Provides the bounded search-history database.
final searchHistoryStoreProvider = Provider<SearchHistoryStore>((ref) {
  return SearchHistoryStore(
    settings: ref.watch(settingsStoreProvider),
  );
});

/// Exposes the list of recent search terms as a stream/future.
final recentSearchesProvider = FutureProvider<List<String>>((ref) async {
  final result = await ref.watch(searchHistoryStoreProvider).recent();
  return switch (result) {
    Success(:final value) => value,
    Failure() => const <String>[],
  };
});

/// Exposes the available category chips relevant to the Indian food market.
final searchCategoriesProvider = Provider<List<String>>((ref) {
  return const ['All', 'Beverages', 'Snacks', 'Dairy', 'Noodles', 'Spices'];
});

/// Drives the search tab with debounced queries, category filters, and typed
/// failure state transitions (Initial, Loading, Success, NotFound, ServerError).
class SearchNotifier extends StateNotifier<NetworkResult<List<Product>>> {
    SearchNotifier({
    required this._history,
    required this._ref,
    Debouncer? debouncer,
  })  : _debouncer = debouncer ?? Debouncer(),
        super(const NetworkResult.initial());

  final SearchHistoryStore _history;
  final Ref _ref;
  final Debouncer _debouncer;

  String _currentQuery = '';
  String _activeCategory = 'All';

  /// Active search category.
  String get activeCategory => _activeCategory;

  /// Current search query text (mirrors the last value passed to [search]).
  String get currentQuery => _currentQuery;

  /// Performs a search with a 300 ms debounce (protecting downstream network
  /// APIs). Updates state instantly to [NetworkState.loading] on first burst.
  void search(String query, {String? category}) {
    final queryText = query.trim();
    if (category != null) {
      _activeCategory = category;
    }

    if (queryText.isEmpty) {
      _debouncer.cancel();
      _currentQuery = '';
      state = const NetworkResult.initial();
      return;
    }

    _currentQuery = queryText;
    state = const NetworkResult.loading();

    // Trigger the actual query after the debounce duration.
    _debouncer.call(() => _executeSearch(queryText, _activeCategory));
  }

  /// Sets the active category and re-triggers search.
  void selectCategory(String category) {
    if (_activeCategory == category) return;
    _activeCategory = category;
    if (_currentQuery.isNotEmpty) {
      state = const NetworkResult.loading();
      _executeSearch(_currentQuery, category);
    }
  }

  Future<void> _executeSearch(String query, String category) async {
    final lookup = _ref.read(productLookupServiceProvider);

    // If a category filter is active, append/use it to guide terms.
    final effectiveQuery = category == 'All' ? query : '$category $query';

    final result = await lookup.searchProducts(effectiveQuery);
    if (!mounted) return;

    switch (result) {
      case Success(:final value):
        if (value.isEmpty) {
          state = const NetworkResult.notFound(
            message: 'No matching products found in the database.',
          );
        } else {
          // Record successful non-empty searches to history
          await _history.add(query);
          _ref.invalidate(recentSearchesProvider);
          state = NetworkResult.success(value);
        }
      case Failure(:final error):
        state = NetworkResult.error(error.message);
    }
  }

  @override
  void dispose() {
    _debouncer.cancel();
    super.dispose();
  }
}

/// Provides the active [SearchNotifier] driving the search tab.
final searchNotifierProvider =
    StateNotifierProvider.autoDispose<SearchNotifier, NetworkResult<List<Product>>>(
  (ref) => SearchNotifier(
    history: ref.watch(searchHistoryStoreProvider),
    ref: ref,
  ),
);
