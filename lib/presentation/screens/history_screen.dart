import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/formatters.dart';
import '../../models/scan_history.dart';
import '../../theme/app_spacing.dart';
import '../providers/synced_history_providers.dart';
import '../widgets/empty_state.dart';
import '../widgets/scan_history_tile.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton_loading.dart';

/// Scan history tab: all recorded scans (offline-first Hive store), grouped
/// and sorted newest-first by date (Today → Yesterday → earlier dates).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  /// Builds the grouped, newest-first row list (date headers + tiles).
  static List<_HistoryRow> _groupRows(List<ScanHistory> scans) {
    final sorted = scans.toList()
      ..sort((a, b) => b.scanTime.compareTo(a.scanTime));

    final rows = <_HistoryRow>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    String? currentSection;
    for (final scan in sorted) {
      final day = DateTime(
        scan.scanTime.year,
        scan.scanTime.month,
        scan.scanTime.day,
      );
      final String section;
      if (day == today) {
        section = 'Today';
      } else if (day == yesterday) {
        section = 'Yesterday';
      } else {
        section = Formatters.formatDate(scan.scanTime.toLocal());
      }
      if (section != currentSection) {
        rows.add(_HistoryRowSection(section));
        currentSection = section;
      }
      rows.add(_HistoryRowScan(scan));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan history')),
      body: ref
          .watch(authAwareScanHistoryProvider)
          .when(
            loading: () => Shimmer(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: 10,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, _) => const ScanHistoryTileSkeleton(),
              ),
            ),
            error: (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  error is AppFailure
                      ? error.message
                      : 'Unexpected history error: $error',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
            data: (scans) {
              if (scans.isEmpty) {
                return const EmptyState(
                  icon: Icons.history_rounded,
                  title: 'No scans yet',
                  subtitle:
                      'Products you scan will show up here with their health '
                      'scores, ready to revisit anytime.',
                  actionLabel: 'Scan a product',
                );
              }
              final rows = _groupRows(scans);
              return ListView.builder(
                padding: const EdgeInsets.only(
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  bottom: AppSpacing.lg,
                ),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  return switch (row) {
                    _HistoryRowSection(:final String section) => Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xs,
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.xs,
                      ),
                      child: SectionHeader(title: section),
                    ),
                    _HistoryRowScan(:final ScanHistory scan) => Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: ScanHistoryTile(
                        scan: scan,
                        onTap: () =>
                            context.push(AppRoutes.productOf(scan.barcode)),
                      ),
                    ),
                  };
                },
              );
            },
          ),
    );
  }
}

/// A single row in the grouped history list: either a date-section header or a
/// scan tile. Sealed so the [ListView] builder can pattern-match exhaustively.
sealed class _HistoryRow {
  const _HistoryRow();
}

/// A date-group header row (e.g. "Today", "Yesterday", "05 Aug 2026").
class _HistoryRowSection extends _HistoryRow {
  const _HistoryRowSection(this.section);
  final String section;
}

/// A scan tile row.
class _HistoryRowScan extends _HistoryRow {
  const _HistoryRowScan(this.scan);
  final ScanHistory scan;
}
