import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../models/ingredient.dart';
import '../../models/product.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../providers/favorites_provider.dart';
import '../providers/product_lookup_providers.dart';
import '../providers/recent_scans_provider.dart';
import '../providers/sync_queue_provider.dart';
import '../utils/ingredient_insights.dart';
import '../providers/user_preferences_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_retry.dart';
import '../widgets/food_profile_card.dart';
import '../widgets/health_assessment_card.dart';
import '../widgets/log_food_button.dart';
import '../widgets/nutrition_facts_card.dart';
import '../widgets/product_image.dart';
import '../widgets/skeleton_loading.dart';

/// Product detail: full profile for a barcode — header, health assessment,
/// nutrition facts and ingredients. Lookups are offline-first via the
/// device cache → Firestore → provider fallback chain.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.barcode});

  final String barcode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(barcode));
    final isFavorite = ref.watch(isFavoriteProvider(barcode));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product'),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            icon: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: isFavorite ? Colors.red : null,
            ),
            onPressed: () async {
              final nowFavorite = !isFavorite;
              await toggleFavorite(ref, barcode);
              unawaited(ref.read(syncQueueServiceProvider.notifier).syncNow());
              ref.invalidate(isFavoriteProvider(barcode));
              ref.invalidate(favoritesProvider);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    nowFavorite
                        ? 'Saved to favorites'
                        : 'Removed from favorites',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: productAsync.when(
        loading: () => const ProductDetailSkeleton(),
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
          final detail = error is AppFailure ? error.message : '$error';
          return ErrorRetry(
            message: 'Could not load this product.\n$detail',
            onRetry: () => ref.invalidate(productDetailProvider(barcode)),
          );
        },
        data: (product) => _ProductDetailView(
          product: product,
          onRetry: () => ref.invalidate(productDetailProvider(barcode)),
          barcode: barcode,
        ),
      ),
    );
  }
}

class _ProductDetailView extends ConsumerWidget {
  const _ProductDetailView({
    required this.product,
    required this.onRetry,
    required this.barcode,
  });

  final Product product;
  final VoidCallback onRetry;
  final String barcode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final score = ref.watch(healthScoreProvider(barcode));
    final preferences = ref.watch(userPreferencesProvider).valueOrNull;

    // Check if there's a previous product to compare with
    final recent = ref.read(recentScansProvider);
    final previousBarcode = recent.length > 1 ? recent[1] : null;

    return RefreshIndicator(
      onRefresh: () async => onRetry(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          // Header image — constrained hero with rounded bottom corners
          // and a 16:9 aspect ratio. Falls back to a vector placeholder.
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(AppSpacing.radiusLg),
                bottomRight: Radius.circular(AppSpacing.radiusLg),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(AppSpacing.radiusLg),
                bottomRight: Radius.circular(AppSpacing.radiusLg),
              ),
              child: ProductImage(
                imageUrl: product.imageUrl,
                borderRadius: 0,
                aspectRatio: 16 / 9,
                fit: BoxFit.cover,
                // A 16:9 full-width hero at ~1080px is plenty crisp; decode at
                // this width instead of the source's native resolution.
                cacheWidth: 1080,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: textTheme.headlineSmall),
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
                HealthAssessmentCard(
                  score: score,
                  hasNutritionData: product.nutrition != null,
                ),
                if (preferences != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  FoodProfileCard(product: product, preferences: preferences),
                ],
                const SizedBox(height: AppSpacing.md),
                if (product.ingredients != null &&
                    product.ingredients!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _IngredientInsightsCard(ingredients: product.ingredients!),
                ],
                if (previousBarcode != null &&
                    previousBarcode != product.barcode &&
                    ref.read(recentScansProvider).length > 1) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.push(
                        AppRoutes.compareProducts(
                          previousBarcode,
                          product.barcode,
                        ),
                      ),
                      icon: const Icon(Icons.compare_arrows_rounded),
                      label: const Text('Compare with previous product'),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (product.nutrition != null)
                  NutritionFactsCard(nutrition: product.nutrition!),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: LogFoodButton(product: product),
                ),
                if (product.ingredients != null &&
                    product.ingredients!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _IngredientsCard(ingredients: product.ingredients!),
                ] else ...[
                  const SizedBox(height: AppSpacing.md),
                  _MissingIngredientsCard(
                    productName: product.name,
                    onCapture: () => context.push(
                      AppRoutes.ingredientCaptureOf(
                        product.barcode,
                        productName: product.name,
                      ),
                    ),
                  ),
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
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class _IngredientInsightsCard extends StatelessWidget {
  const _IngredientInsightsCard({required this.ingredients});

  final List<Ingredient> ingredients;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final insight = IngredientInsights.analyze(ingredients);
    final riskColor = switch (insight.riskLevel) {
      'high' => scheme.error,
      'moderate' => AppColors.warning,
      'low' => AppColors.success,
      _ => scheme.primary,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology_outlined, color: riskColor),
                const SizedBox(width: AppSpacing.sm),
                Text('Food understanding', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: riskColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                insight.summary,
                style: textTheme.labelLarge?.copyWith(color: riskColor),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (insight.flags.isNotEmpty) ...[
              ...insight.flags.map(
                (flag) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: flag.severity == 'high'
                            ? scheme.error
                            : AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '${flag.label}: ${flag.detail}',
                          style: textTheme.bodyMedium?.copyWith(
                            height: 1.45,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Text(
                'This ingredient list looks relatively familiar and less heavily processed.',
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (insight.explanations.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Why it matters', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              ...insight.explanations.map(
                (explanation) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          explanation,
                          style: textTheme.bodyMedium?.copyWith(
                            height: 1.45,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IngredientsCard extends StatelessWidget {
  const _IngredientsCard({required this.ingredients});

  final List<Ingredient> ingredients;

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
              ingredients.map((e) => e.name).join(', '),
              style: textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when a product has no ingredient data, inviting the user to capture
/// the ingredient list from the label (OCR + user submission).
class _MissingIngredientsCard extends StatelessWidget {
  const _MissingIngredientsCard({
    required this.productName,
    required this.onCapture,
  });

  final String productName;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline_rounded, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Text('No ingredients yet', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Our database does not have the ingredient list for '
              '"$productName". Help others by scanning the label!',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onCapture,
              icon: const Icon(Icons.document_scanner_rounded),
              label: const Text('Scan ingredients from label'),
            ),
          ],
        ),
      ),
    );
  }
}
