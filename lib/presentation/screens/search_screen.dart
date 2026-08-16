import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../models/product.dart';
import '../../theme/app_spacing.dart';
import '../providers/product_lookup_providers.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_retry.dart';
import '../widgets/product_image.dart';

/// Text search screen against the offline-first pipeline — the on-device
/// cache (so previously scanned products stay searchable offline) plus the
/// remote provider chain.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    setState(() => _query = value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(productSearchProvider(_query));

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: _submit,
          decoration: const InputDecoration(
            hintText: 'Search products, brands…',
            border: InputBorder.none,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            onPressed: () => _submit(_controller.text),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: _query.isEmpty
          ? const EmptyState(
              icon: Icons.search_rounded,
              title: 'Search the food database',
              subtitle:
                  'Try "maggi", "biscuit", "peanut butter" or a brand name '
                  'to find products and their health scores.',
            )
          : resultsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorRetry(
                message: 'Search failed.\n$error',
                onRetry: () => ref.invalidate(productSearchProvider(_query)),
              ),
              data: (results) {
                if (results.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matches for "$_query"',
                    subtitle:
                        'Try a different spelling or a broader term like '
                        'the category (e.g. "chips").',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: results.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) =>
                      _ProductResultTile(product: results[index]),
                );
              },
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
