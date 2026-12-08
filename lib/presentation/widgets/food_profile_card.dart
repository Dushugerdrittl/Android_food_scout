import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../models/user_preferences.dart';
import '../../theme/app_spacing.dart';
import '../utils/food_profile_assessment.dart';

class FoodProfileCard extends StatelessWidget {
  const FoodProfileCard({
    super.key,
    required this.product,
    required this.preferences,
  });

  final Product product;
  final UserPreferences preferences;

  @override
  Widget build(BuildContext context) {
    if (preferences.allergens.isEmpty && preferences.nutritionGoals.isEmpty) {
      return const SizedBox.shrink();
    }

    final assessment = FoodProfileAssessment.evaluate(
      product: product,
      selectedAllergens: preferences.allergens,
      nutritionGoals: preferences.nutritionGoals,
    );
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasMatches =
        assessment.matchedAllergens.isNotEmpty ||
        assessment.hasUnspecifiedAllergen;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your food profile', style: textTheme.titleMedium),
            if (preferences.allergens.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    hasMatches
                        ? Icons.warning_amber_rounded
                        : assessment.hasIngredientData
                        ? Icons.info_outline_rounded
                        : Icons.help_outline_rounded,
                    color: hasMatches ? scheme.error : scheme.tertiary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      !assessment.hasIngredientData
                          ? 'Allergen check unavailable: ingredient data is '
                                'not listed.'
                          : hasMatches
                          ? assessment.matchedAllergens.isNotEmpty
                                ? 'Possible match in listed ingredients: '
                                      '${assessment.matchedAllergens.join(', ')}.'
                                : 'Product data flags an allergen, but does '
                                      'not identify which one.'
                          : 'No selected allergens were detected in the '
                                'listed ingredients.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: hasMatches ? scheme.error : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'This check can miss incomplete labels or cross-contact. '
                'Always verify the package, especially for allergies.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (assessment.goalObservations.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Your nutrition focus', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              for (final observation in assessment.goalObservations)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(observation, style: textTheme.bodyMedium),
                ),
              Text(
                'Nutrition values are per 100 g; use the serving-size helper '
                'below for a portion estimate.',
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
