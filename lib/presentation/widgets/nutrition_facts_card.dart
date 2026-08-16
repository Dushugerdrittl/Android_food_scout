import 'package:flutter/material.dart';

import '../../models/nutrition.dart';
import '../../theme/app_spacing.dart';

/// Nutrition-facts panel rendered in a label-style card.
class NutritionFactsCard extends StatelessWidget {
  const NutritionFactsCard({super.key, required this.nutrition});

  final Nutrition nutrition;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nutrition facts',
              style: textTheme.titleMedium,
            ),
            if (nutrition.servingSize != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'per ${nutrition.servingSize!}',
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const Divider(height: AppSpacing.lg),
            _NutrientRow(
              label: 'Energy',
              value: nutrition.calories,
              unit: 'kcal',
              bold: true,
            ),
            _NutrientRow(
              label: 'Protein',
              value: nutrition.protein,
              unit: 'g',
            ),
            _NutrientRow(
              label: 'Total fat',
              value: nutrition.fat,
              unit: 'g',
            ),
            _NutrientRow(
              label: 'Saturated fat',
              value: nutrition.saturatedFat,
              unit: 'g',
            ),
            _NutrientRow(
              label: 'Carbohydrates',
              value: nutrition.carbohydrates,
              unit: 'g',
            ),
            _NutrientRow(
              label: 'Sugar',
              value: nutrition.sugar,
              unit: 'g',
            ),
            _NutrientRow(
              label: 'Fibre',
              value: nutrition.fiber,
              unit: 'g',
            ),
            _NutrientRow(
              label: 'Sodium',
              value: nutrition.sodium,
              unit: 'mg',
            ),
            if (_allUnknown) ...[
              const Divider(height: AppSpacing.lg),
              Text(
                'No nutrition data reported for this product.',
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool get _allUnknown =>
      nutrition.calories == null &&
      nutrition.protein == null &&
      nutrition.fat == null &&
      nutrition.saturatedFat == null &&
      nutrition.carbohydrates == null &&
      nutrition.sugar == null &&
      nutrition.fiber == null &&
      nutrition.sodium == null;
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow({
    required this.label,
    required this.value,
    required this.unit,
    this.bold = false,
  });

  final String label;
  final double? value;
  final String unit;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = bold
        ? textTheme.titleMedium
        : textTheme.bodyMedium;

    final valueText = value == null
        ? '—'
        : value == value!.roundToDouble()
            ? '${value!.round()}'
            : value!.toStringAsFixed(1);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text('$valueText $unit', style: style),
        ],
      ),
    );
  }
}
