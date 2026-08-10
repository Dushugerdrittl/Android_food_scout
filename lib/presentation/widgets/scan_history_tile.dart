import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/scan_history.dart';
import '../../theme/app_spacing.dart';
import 'health_score_gauge.dart';
import 'product_image.dart';

/// List tile for a single scanned product (history + home recent scans).
class ScanHistoryTile extends StatelessWidget {
  const ScanHistoryTile({super.key, required this.scan, this.onTap});

  final ScanHistory scan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final score = scan.healthScore?.overallScore?.toInt();

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        leading: ProductImage(
          imageUrl: scan.image,
          width: 56,
          height: 56,
          borderRadius: AppSpacing.radiusSm,
        ),
        title: Text(
          scan.productName ?? 'Unknown product',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            '${scan.barcode}  •  ${_formatScanTime(scan.scanTime)}',
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        trailing: score == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: HealthScoreGauge.colorFor(score)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  '$score',
                  style: textTheme.labelLarge?.copyWith(
                    color: HealthScoreGauge.colorFor(score),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      ),
    );
  }

  String _formatScanTime(DateTime time) {
    final local = time.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final difference = today.difference(day).inDays;

    if (difference == 0) {
      final hour = local.hour.toString().padLeft(2, '0');
      final minute = local.minute.toString().padLeft(2, '0');
      return 'Today, $hour:$minute';
    }
    if (difference == 1) {
      final hour = local.hour.toString().padLeft(2, '0');
      final minute = local.minute.toString().padLeft(2, '0');
      return 'Yesterday, $hour:$minute';
    }
    return Formatters.formatDate(local);
  }
}
