import 'package:flutter/material.dart';

import '../../models/user_choice.dart';
import '../../theme/app_spacing.dart';
import '../utils/weekly_food_insights.dart';

class WeeklyFoodInsightsCard extends StatelessWidget {
  const WeeklyFoodInsightsCard({super.key, required this.entries});

  final List<UserChoice> entries;

  @override
  Widget build(BuildContext context) {
    final report = WeeklyFoodInsights.analyze(entries);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_rounded, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Text('Your last 7 days', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              report.loggedFoodCount == 0
                  ? 'Log a product as eaten to start your personal nutrition '
                        'summary. Scanning by itself is not counted.'
                  : '${report.loggedFoodCount} logged '
                        '${report.loggedFoodCount == 1 ? 'food' : 'foods'}; '
                        '${report.withNutritionCount} with label nutrition data.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (report.loggedFoodCount > 0) ...[
              const SizedBox(height: AppSpacing.md),
              _InsightRow(
                label: 'Energy',
                value: report.calories,
                unit: 'kcal',
              ),
              _InsightRow(label: 'Sugar', value: report.sugarGrams, unit: 'g'),
              _InsightRow(
                label: 'Sodium',
                value: report.sodiumMilligrams,
                unit: 'mg',
              ),
              _InsightRow(label: 'Fibre', value: report.fiberGrams, unit: 'g'),
              _InsightRow(
                label: 'Protein',
                value: report.proteinGrams,
                unit: 'g',
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Estimates from available product labels and the portions '
                'you logged. This is not a complete food diary or medical '
                'advice.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final double? value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final amount = value;
    final display = value == null
        ? 'Not listed'
        : '${amount == amount!.roundToDouble() ? amount.round() : amount.toStringAsFixed(1)} $unit';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(display, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
