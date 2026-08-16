import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../presentation/providers/auth_providers.dart';
import '../../theme/app_spacing.dart';
import '../providers/history_providers.dart';
import '../providers/synced_history_providers.dart';
import '../widgets/empty_state.dart';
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

    if (confirmed != true) return;

    // Clear cloud history if authenticated
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid != null && uid.isNotEmpty) {
      // This is a placeholder for a future bulk-delete cloud function.
      // For now, we'll just clear local and invalidate the cloud provider.
    }

    await ref.read(scanHistoryControllerProvider.notifier).clear();
    ref.invalidate(authAwareScanHistoryProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan history'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            onPressed: () => _confirmClear(context, ref),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ref.watch(authAwareScanHistoryProvider).when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Could not load your recent scans.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ),
        data: (scans) {
          if (scans.isEmpty) {
            return const EmptyState(
              icon: Icons.history_rounded,
              title: 'No scans yet',
              subtitle: 'Products you scan will show up here with their health '
                  'scores, ready to revisit anytime.',
              actionLabel: 'Scan a product',
            );
          }
          return ListView.builder(
            itemCount: scans.length,
            itemBuilder: (context, index) {
              final scan = scans[index];
              return ScanHistoryTile(
                scan: scan,
                onTap: () => context.push(AppRoutes.productOf(scan.barcode)),
              );
            },
          );
        },
      ),
    );
  }
}
