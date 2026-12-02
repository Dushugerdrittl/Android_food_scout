import 'package:flutter/material.dart';

import '../../models/nutrition.dart';
import '../../theme/app_spacing.dart';

/// Nutrition-facts panel rendered in a label-style card.
///
/// Null nutrient values are shown as 'Not listed' instead of raw dashes,
/// and rows for which the value is unknown are hidden entirely when all
/// values are null (gracefully degrading to an inline message).
class NutritionFactsCard extends StatelessWidget {
  const NutritionFactsCard({super.key, required this.nutrition});

  final Nutrition nutrition;

  @override
  Widget build(BuildContext context) {
    final rows = _NutrientData.listFor(nutrition);
    final allNull = rows.every((r) => r.value == null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nutrition facts',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (nutrition.servingSize != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'per ${nutrition.servingSize!}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
            if (allNull) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No nutrition data reported for this product.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.xs),
              const Divider(height: AppSpacing.lg),
              for (final row in rows)
                _NutrientRow(
                  label: row.label,
                  value: row.value,
                  unit: row.unit,
                  bold: row.bold,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Lightweight data holder for a single nutrient row.
class _NutrientData {
  _NutrientData({
    required this.label,
    required this.value,
    required this.unit,
    required this.bold,
  });

  final String label;
  final double? value;
  final String unit;
  final bool bold;

  static List<_NutrientData> listFor(Nutrition n) => [
        _NutrientData(label: 'Energy', value: n.calories, unit: 'kcal', bold: true),
        _NutrientData(label: 'Protein', value: n.protein, unit: 'g', bold: false),
        _NutrientData(label: 'Total fat', value: n.fat, unit: 'g', bold: false),
        _NutrientData(label: 'Saturated fat', value: n.saturatedFat, unit: 'g', bold: false),
        _NutrientData(label: 'Carbohydrates', value: n.carbohydrates, unit: 'g', bold: false),
        _NutrientData(label: 'Sugar', value: n.sugar, unit: 'g', bold: false),
        _NutrientData(label: 'Fibre', value: n.fiber, unit: 'g', bold: false),
        _NutrientData(label: 'Sodium', value: n.sodium, unit: 'mg', bold: false),
      ];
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
    final style = bold ? textTheme.titleMedium : textTheme.bodyMedium;

    final display = value == null
        ? 'Not listed'
        : value == value!.roundToDouble()
            ? '${value!.round()}'
            : value!.toStringAsFixed(1);

    final valueColor = value == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(
            '$display $unit',
            style: style?.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}
