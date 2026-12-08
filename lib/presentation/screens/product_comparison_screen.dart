import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scout_analysis/presentation/providers/product_lookup_providers.dart';
import 'package:scout_analysis/presentation/providers/user_preferences_provider.dart';
import 'package:scout_analysis/presentation/utils/product_comparison.dart';
import 'package:scout_analysis/theme/app_colors.dart';
import 'package:scout_analysis/theme/app_spacing.dart';

/// Part 2: Product comparison route — loads two products and shows comparison.
class ProductComparisonRoute extends ConsumerWidget {
  const ProductComparisonRoute({
    super.key,
    required this.barcodeA,
    required this.barcodeB,
  });

  final String barcodeA;
  final String barcodeB;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAAsync = ref.watch(productDetailProvider(barcodeA));
    final productBAsync = ref.watch(productDetailProvider(barcodeB));

    return productAAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('Compare products')),
        body: const Center(child: Text('Could not load first product')),
      ),
      data: (productA) => productBAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('Compare products')),
          body: const Center(child: Text('Could not load second product')),
        ),
        data: (productB) {
          final preferences = ref.watch(userPreferencesProvider).valueOrNull;
          final result = ProductComparison.compare(
            productA,
            productB,
            selectedAllergens: preferences?.allergens ?? const [],
            nutritionGoals: preferences?.nutritionGoals ?? const [],
          );
          return ProductComparisonView(result: result);
        },
      ),
    );
  }
}

/// Part 2: Side-by-side comparison view for two products.
///
/// Shows health scores, ingredient risk levels, and a clear recommendation
/// on which product is the smarter choice.
class ProductComparisonView extends StatelessWidget {
  const ProductComparisonView({super.key, required this.result});

  final ProductComparisonResult result;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Compare products')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Recommendation header
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.winner == 'tie'
                        ? 'Comparison summary'
                        : result.scoreA != null &&
                              result.scoreB != null &&
                              result.scoreA != result.scoreB
                        ? 'Higher estimated score'
                        : 'Ingredient profile comparison',
                    style: textTheme.titleLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    result.recommendation,
                    style: textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Values are compared per 100 g where available. Scores '
                    'and ingredient checks are estimates; incomplete product '
                    'data can change the comparison. Always verify allergy '
                    'information on the package.',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Side-by-side cards
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ProductCard(
                    name: result.productAName,
                    score: result.scoreA,
                    riskLevel: result.riskLevelA,
                    isWinner: result.winner == 'A',
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _ProductCard(
                    name: result.productBName,
                    score: result.scoreB,
                    riskLevel: result.riskLevelB,
                    isWinner: result.winner == 'B',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Detailed findings
            if (result.detailedFindings.isNotEmpty) ...[
              Text('Key differences', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              ...result.detailedFindings.map(
                (finding) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          finding,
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
            ],
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.name,
    required this.score,
    required this.riskLevel,
    required this.isWinner,
  });

  final String name;
  final int? score;
  final String riskLevel;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final riskColor = switch (riskLevel) {
      'high' => scheme.error,
      'moderate' => AppColors.warning,
      'low' => AppColors.success,
      _ => scheme.primary,
    };

    return Card(
      elevation: isWinner ? 8 : 1,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: isWinner
              ? Border.all(color: scheme.primary, width: 2)
              : Border.all(color: scheme.outlineVariant, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isWinner) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '✓ Compares more favorably',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(
              name,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(Icons.star_rounded, color: scheme.primary, size: 20),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  score == null ? '—' : '$score',
                  style: textTheme.headlineSmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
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
                'Risk: $riskLevel',
                style: textTheme.labelSmall?.copyWith(
                  color: riskColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
