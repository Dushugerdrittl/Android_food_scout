import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../providers/history_providers.dart';
import '../providers/merged_scan_history_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/synced_history_providers.dart';
import '../providers/user_choice_history_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/habit_insights_card.dart';
import '../widgets/weekly_food_insights_card.dart';
import '../widgets/scan_history_tile.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton_loading.dart';

/// Home tab: greeting, quick actions and the most recent scans.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentScans = ref.watch(authAwareScanHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Food Scout'),
            Text(
              'Scan • Learn • Choose better',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(scanHistoryControllerProvider);
          ref.invalidate(mergedScanHistoryProvider);
        },
        child: Consumer(
          builder: (context, ref, _) {
            final choicesAsync = ref.watch(userChoiceHistoryProvider);
            final streakEnabled = ref.watch(streakEnabledProvider);
            final streakCount = ref.watch(streakProvider);
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _GreetingCard(),
                const SectionSpacer(),
                _QuickActions(),
                if (streakEnabled && streakCount > 0) ...[
                  const SectionSpacer(),
                  _StreakCard(count: streakCount),
                ],
                choicesAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (choices) {
                    final hasScans = choices.any(
                      (choice) =>
                          choice.consumedAt == null && choice.score != null,
                    );
                    return Column(
                      children: [
                        const SectionSpacer(),
                        WeeklyFoodInsightsCard(entries: choices),
                        if (hasScans) ...[
                          const SectionSpacer(),
                          HabitInsightsCard(choices: choices),
                        ],
                      ],
                    );
                  },
                ),
                const SectionSpacer(),
                SectionHeader(
                  title: 'Recent scans',
                  actionLabel: 'View all',
                  onAction: () => context.go(AppRoutes.history),
                ),
                const SectionSpacer(),
                recentScans.when(
                  loading: () => Shimmer(
                    child: Column(
                      children: [
                        for (var i = 0; i < 5; i++) ...[
                          const ScanHistoryTileSkeleton(),
                          if (i < 4) const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                  error: (error, _) => Text(
                    error is AppFailure
                        ? error.message
                        : 'Unexpected history error: $error',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  data: (scans) {
                    if (scans.isEmpty) {
                      return const EmptyState(
                        icon: Icons.qr_code_scanner_rounded,
                        title: 'No scans yet',
                        subtitle:
                            'Scan a product barcode to see its health score here.',
                        actionLabel: 'Start scanning',
                      );
                    }
                    final recent = scans.take(5).toList();
                    return Column(
                      children: [
                        for (final scan in recent)
                          ScanHistoryTile(
                            scan: scan,
                            onTap: () =>
                                context.push(AppRoutes.productOf(scan.barcode)),
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Time-of-day greeting card with the app's green gradient.
class _GreetingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting 👋',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Ready to make a healthier choice today?',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

/// Displays the weekly scan streak.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              color: scheme.onTertiaryContainer,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weekly Streak',
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                  Text(
                    '$count consecutive active '
                    '${count == 1 ? 'week' : 'weeks'} — keep it up!',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onTertiaryContainer.withValues(alpha: 0.8),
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

/// Three quick-action cards: Scan, Search, Manual entry.
class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionCard(
            icon: Icons.qr_code_scanner_rounded,
            label: 'Scan',
            onTap: () => context.go(AppRoutes.scan),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.search_rounded,
            label: 'Search',
            onTap: () => context.push(AppRoutes.search),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.edit_note_rounded,
            label: 'Manual',
            onTap: () => context.push(AppRoutes.manualEntry),
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            children: [
              Icon(icon, size: 28, color: scheme.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(label, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}
