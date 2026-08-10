import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../models/product.dart';
import '../../theme/app_spacing.dart';
import '../providers/product_lookup_providers.dart';
import '../utils/health_score_calculator.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_retry.dart';
import '../widgets/health_assessment_card.dart';
import '../widgets/nutrition_facts_card.dart';
import '../widgets/product_image.dart';

/// Product detail: full profile for a barcode — header, health assessment,
/// nutrition facts and ingredients. Lookups are offline-first via the
/// device cache → Firestore → Open Food Facts pipeline.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.barcode});

  final String barcode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(barcode));

    return Scaffold(
      appBar: AppBar(title: const Text('Product')),
      body: productAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) {
          if (error is NotFoundFailure) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Product not found',
              subtitle:
                  'We could not find this product in our database or on '
                  'Open Food Facts. Try the text search or check the '
                  'barcode number.',
              actionLabel: 'Try manual entry',
              onAction: () => context.push(AppRoutes.manualEntry),
            );
          }
          return ErrorRetry(
            message: 'Could not load this product.\n$error',
            onRetry: () => ref.invalidate(productDetailProvider(barcode)),
          );
        },
        data: (product) => _ProductDetailView(
          product: product,
          onRetry: () => ref.invalidate(productDetailProvider(barcode)),
        ),
      ),
    );
  }
}

class _ProductDetailView extends StatelessWidget {
  const _ProductDetailView({required this.product, required this.onRetry});

  final Product product;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final score = healthScoreCalculator.calculate(
      nutrition: product.nutrition,
      ingredients: product.ingredients,
    );

    return RefreshIndicator(
      onRefresh: () async => onRetry(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          // Header image.
          SizedBox(
            height: 240,
            width: double.infinity,
            child: ProductImage(
              imageUrl: product.imageUrl,
              borderRadius: 0,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: textTheme.headlineSmall,
                ),
                if (product.brand != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    product.brand!,
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _InfoChip(
                      icon: Icons.qr_code_2_rounded,
                      label: product.barcode,
                    ),
                    if (product.country != null)
                      _InfoChip(
                        icon: Icons.public_rounded,
                        label: _countryName(product.country!),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                HealthAssessmentCard(score: score),
                const SizedBox(height: AppSpacing.md),
                if (product.nutrition != null)
                  NutritionFactsCard(nutrition: product.nutrition!),
                if (product.ingredients != null &&
                    product.ingredients!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _IngredientsCard(ingredients: product.ingredients!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _countryName(String code) {
    switch (code.toUpperCase()) {
      case 'IN':
        return 'India';
      case 'US':
        return 'USA';
      case 'GB':
        return 'UK';
      default:
        return code.toUpperCase();
    }
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _IngredientsCard extends StatelessWidget {
  const _IngredientsCard({required this.ingredients});

  final List<String> ingredients;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ingredients', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              ingredients.join(', '),
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
