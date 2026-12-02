import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/network/network_state.dart';
import '../../models/product.dart';
import '../../theme/app_spacing.dart';
import '../providers/search_providers.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_retry.dart';
import '../widgets/product_image.dart';

/// Text search screen driving a debounced, offline-capable pipeline.
///
/// Supports category filtering, autocomplete-like recent history suggestions,
/// and reactive state transitions (Initial, Loading, Success, NotFound, ServerError).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    ref.read(searchNotifierProvider.notifier).search(value);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchNotifierProvider);
    final activeCategory = ref.watch(searchNotifierProvider.notifier).activeCategory;
    final categories = ref.watch(searchCategoriesProvider);
    final recentSearchesAsync = ref.watch(recentSearchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onQueryChanged,
          decoration: const InputDecoration(
            hintText: 'Search products, brands...',
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: () {
                _controller.clear();
                _onQueryChanged('');
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = category == activeCategory;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      ref
                          .read(searchNotifierProvider.notifier)
                          .selectCategory(category);
                    }
                  },
                );
              },
            ),
          ),
        ),
      ),
      body: switch (searchState.state) {
        NetworkState.initial => _buildInitialView(recentSearchesAsync),
        NetworkState.loading => const Center(
            child: CircularProgressIndicator(),
          ),
        NetworkState.notFound => EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matches found',
            subtitle: searchState.message ??
                'Try a different spelling or select "All" categories.',
          ),
        NetworkState.serverError => ErrorRetry(
            message: searchState.message ?? 'Search failed. Please try again.',
            onRetry: () => ref
                .read(searchNotifierProvider.notifier)
                .search(_controller.text),
          ),
        NetworkState.success => ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: searchState.data!.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) =>
                _ProductResultTile(product: searchState.data![index]),
          ),
      },
    );
  }

  Widget _buildInitialView(AsyncValue<List<String>> recentSearchesAsync) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          recentSearchesAsync.when(
            data: (searches) {
              if (searches.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Searches',
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: searches.map((search) {
                        return ActionChip(
                          avatar: const Icon(Icons.history_rounded, size: 16),
                          label: Text(search),
                          onPressed: () {
                            _controller.text = search;
                            _onQueryChanged(search);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
          ),
          const Divider(),
          const EmptyState(
            icon: Icons.search_rounded,
            title: 'Search the food database',
            subtitle:
                'Try typing "maggi", "biscuit", "peanut butter" or a brand name '
                'to analyze the health scores of products.',
          ),
        ],
      ),
    );
  }
}

class _ProductResultTile extends StatelessWidget {
  const _ProductResultTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        onTap: () => context.push(AppRoutes.productOf(product.barcode)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        leading: ProductImage(
          imageUrl: product.imageUrl,
          width: 56,
          height: 56,
          borderRadius: AppSpacing.radiusSm,
        ),
        title: Text(
          product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium,
        ),
        subtitle: product.brand == null
            ? null
            : Text(
                product.brand!,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
        trailing: Text(
          product.barcode,
          style: textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
