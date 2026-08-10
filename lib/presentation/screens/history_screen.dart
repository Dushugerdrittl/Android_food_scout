import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../theme/app_spacing.dart';
import '../providers/history_providers.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_retry.dart';
import '../widgets/scan_history_tile.dart';

/// Scan history tab: all recorded scans (offline-first Hive store),
/// newest first, with bulk clear.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear scan history?'),
        content: const Text(
          'This removes all scanned products from this device. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(scanHistoryControllerProvider.notifier).clear();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scansAsync = ref.watch(scanHistoryControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan history'),
        actions: [
          scansAsync.maybeWhen(
            data: (scans) => scans.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear history',
                    onPressed: () => _confirmClear(context, ref),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: scansAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorRetry(
          message: 'Could not load your scan history.\n$error',
          onRetry: () => ref.invalidate(scanHistoryControllerProvider),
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
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(scanHistoryControllerProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: scans.length,
              itemBuilder: (context, index) {
                final scan = scans[index];
                return ScanHistoryTile(
                  scan: scan,
                  onTap: () =>
                      context.push(AppRoutes.productOf(scan.barcode)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
