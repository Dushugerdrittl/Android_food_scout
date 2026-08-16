import 'package:flutter/material.dart';
import 'package:scout_analysis/models/user_choice.dart';
import 'package:scout_analysis/presentation/utils/habit_insights.dart';
import 'package:scout_analysis/theme/app_colors.dart';
import 'package:scout_analysis/theme/app_spacing.dart';

/// Part 3: Displays user's habit insights and progress on their food literacy journey.
class HabitInsightsCard extends StatelessWidget {
  const HabitInsightsCard({super.key, required this.choices});

  final List<UserChoice> choices;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final insights = HabitInsights.analyze(choices);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.trending_up_rounded,
                  color: insights.isImproving ? AppColors.success : scheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('Your food journey', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Stats row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatBox(
                  label: 'Scans',
                  value: '${insights.totalScans}',
                  icon: Icons.qr_code_2_rounded,
                ),
                _StatBox(
                  label: 'Avg Score',
                  value: '${insights.averageScore}',
                  icon: Icons.star_rounded,
                ),
                _StatBox(
                  label: 'Streak',
                  value: '${insights.streakDays}d',
                  icon: Icons.local_fire_department_rounded,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Trend text
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: insights.isImproving
                    ? AppColors.success.withValues(alpha: 0.12)
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Text(
                insights.trendText,
                style: textTheme.bodyMedium?.copyWith(
                  color: insights.isImproving ? AppColors.success : scheme.onSurface,
                  height: 1.45,
                ),
              ),
            ),
            if (insights.achievements.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Achievements', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: insights.achievements
                    .map((achievement) => Chip(label: Text(achievement)))
                    .toList(),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            // Next tip
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outlined, color: scheme.primary, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      insights.nextTip,
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: scheme.primary),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: textTheme.headlineSmall?.copyWith(color: scheme.primary),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
