import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/nutrition.dart';
import '../../presentation/utils/nutrition_portion.dart';
import '../../theme/app_spacing.dart';

/// Label facts are stored per 100 g; this card also estimates a chosen portion.
class NutritionFactsCard extends StatefulWidget {
  const NutritionFactsCard({super.key, required this.nutrition});

  final Nutrition nutrition;

  @override
  State<NutritionFactsCard> createState() => _NutritionFactsCardState();
}

class _NutritionFactsCardState extends State<NutritionFactsCard> {
  late final TextEditingController _portionController;
  late double _portionGrams;

  @override
  void initState() {
    super.initState();
    _portionGrams =
        NutritionPortion.servingGrams(widget.nutrition.servingSize) ?? 100;
    _portionController = TextEditingController(text: _format(_portionGrams));
  }

  @override
  void dispose() {
    _portionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nutrition = NutritionPortion.forGrams(
      widget.nutrition,
      _portionGrams,
    );
    final rows = _NutrientData.listFor(nutrition);
    final allNull = rows.every((row) => row.value == null);
    final scheme = Theme.of(context).colorScheme;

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
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Source values are per 100 g. '
              '${widget.nutrition.servingSize?.trim().isNotEmpty == true ? 'Package serving: ${widget.nutrition.servingSize}.' : ''}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Adjust portion',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _portionController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
                    ],
                    textAlign: TextAlign.end,
                    decoration: const InputDecoration(
                      labelText: 'Grams',
                      suffixText: 'g',
                      isDense: true,
                    ),
                    onChanged: (value) {
                      final grams = double.tryParse(value);
                      if (grams == null ||
                          !grams.isFinite ||
                          grams <= 0 ||
                          grams > 5000) {
                        return;
                      }
                      setState(() => _portionGrams = grams);
                    },
                  ),
                ),
              ],
            ),
            if (allNull) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No nutrition data reported for this product.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Estimated values for ${_format(_portionGrams)} g',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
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

  String _format(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}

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
    _NutrientData(
      label: 'Saturated fat',
      value: n.saturatedFat,
      unit: 'g',
      bold: false,
    ),
    _NutrientData(
      label: 'Carbohydrates',
      value: n.carbohydrates,
      unit: 'g',
      bold: false,
    ),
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
          Text('$display $unit', style: style?.copyWith(color: valueColor)),
        ],
      ),
    );
  }
}
