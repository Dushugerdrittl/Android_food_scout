import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../providers/history_providers.dart';
import '../providers/merged_scan_history_provider.dart';
import '../providers/synced_history_providers.dart';
import '../providers/user_choice_history_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/habit_insights_card.dart';
import '../widgets/scan_history_tile.dart';
import '../widgets/section_header.dart';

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
            final choices = ref.watch(userChoiceHistoryProvider);
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _GreetingCard(),
                const SectionSpacer(),
                _QuickActions(),
                if (choices.isNotEmpty) ...[
                  const SectionSpacer(),
                  HabitInsightsCard(choices: choices),
                ],
                const SectionSpacer(),
                SectionHeader(
                  title: 'Recent scans',
                  actionLabel: 'View all',
                  onAction: () => context.go(AppRoutes.history),
                ),
            const SectionSpacer(),
            recentScans.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => Text(
                'Could not load your recent scans.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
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
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white70,
                ),
          ),
        ],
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
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
