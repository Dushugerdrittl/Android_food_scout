import 'package:flutter/material.dart';

import '../../models/health_score.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'health_score_gauge.dart';

/// Full health assessment panel: gauge + positives / warnings /
/// recommendations for a product.
class HealthAssessmentCard extends StatelessWidget {
  const HealthAssessmentCard({
    super.key,
    required this.score,
    this.hasNutritionData = true,
  });

  final HealthScore score;
  final bool hasNutritionData;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Health assessment', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            Center(child: HealthScoreGauge(score: score.overallScore?.toInt())),
            const SizedBox(height: AppSpacing.lg),
            if (score.positives != null && score.positives!.isNotEmpty)
              _FindingsSection(
                icon: Icons.check_circle_rounded,
                color: AppColors.success,
                title: 'Positives',
                items: score.positives!,
              ),
            if (score.warnings != null && score.warnings!.isNotEmpty)
              _FindingsSection(
                icon: Icons.warning_amber_rounded,
                color: AppColors.warning,
                title: 'Watch out',
                items: score.warnings!,
              ),
            if (score.recommendations != null &&
                score.recommendations!.isNotEmpty)
              _FindingsSection(
                icon: Icons.tips_and_updates_rounded,
                color: AppColors.info,
                title: 'Recommendations',
                items: score.recommendations!,
              ),
            const SizedBox(height: AppSpacing.sm),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('How this score works'),
              childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
              children: [
                Text(
                  hasNutritionData
                      ? 'This is a rule-based 0–100 estimate using the '
                            'reported nutrition per 100 g: sugar, sodium, '
                            'total and saturated fat, energy, fibre, and '
                            'protein. Higher means the listed profile scored '
                            'more favorably under these rules.'
                      : 'Nutrition facts are missing. Any estimate shown may '
                            'use ingredient-list length only and should not be '
                            'compared with a complete nutrition-based score.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Product data can be incomplete or outdated. This score is '
                  'for general information, not medical advice.',
                  style: textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FindingsSection extends StatelessWidget {
  const _FindingsSection({
    required this.icon,
    required this.color,
    required this.title,
    required this.items,
  });

  final IconData icon;
  final Color color;
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSpacing.xs),
              Text(title, style: textTheme.labelLarge?.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: SizedBox(
                      width: 6,
                      height: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.info,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(item, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
