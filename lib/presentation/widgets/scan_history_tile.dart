import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/scan_history.dart';
import '../../models/user_choice.dart';
import '../../theme/app_spacing.dart';
import 'health_score_gauge.dart';
import 'product_image.dart';

/// List tile for a single scanned product (history + home recent scans).
class ScanHistoryTile extends StatelessWidget {
  const ScanHistoryTile({
    super.key,
    required this.scan,
    required this.onTap,
    this.onReScan,
  });

  const ScanHistoryTile.fromChoice({
    // ignore: unused_element
    super.key,
    required UserChoice choice,
    this.onTap,
    this.onReScan,
  }) : scan = choice;

  final dynamic scan; // Can be ScanHistory or UserChoice
  final VoidCallback? onTap;
  final VoidCallback? onReScan;

  String get _barcode {
    if (scan is ScanHistory) return scan.barcode;
    if (scan is UserChoice) return scan.id;
    return '...';
  }

  String? get _productName => scan.productName;
  String? get _imageUrl {
    if (scan is ScanHistory) return scan.image;
    return null; // UserChoice doesn't store image
  }

  DateTime get _scanTime {
    if (scan is ScanHistory) return scan.scanTime;
    if (scan is UserChoice) return scan.scannedAt;
    return DateTime.now();
  }

  int? get _score {
    if (scan is ScanHistory) return scan.healthScore?.overallScore?.toInt();
    if (scan is UserChoice) return scan.score;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final score = _score;

    return Card(
      child: ListTile(
        onTap: onTap,
        onLongPress: onReScan,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        leading: ProductImage(
          imageUrl: _imageUrl,
          width: 56,
          height: 56,
          borderRadius: AppSpacing.radiusSm,
          // 56dp tile ≈ 168 physical px on a 3x device.
          cacheWidth: 56 * 3,
        ),
        title: Text(
          _productName ?? 'Unknown product',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            '$_barcode  •  ${_formatScanTime(_scanTime)}',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: score == null
            ? null
            : Tooltip(
                message: HealthScoreGauge.labelFor(score),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: HealthScoreGauge.colorFor(
                      score,
                    ).withValues(alpha: 0.12),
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
