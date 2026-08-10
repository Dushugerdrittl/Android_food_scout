import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Circular health-score gauge.
///
/// Displays the 0–100 score as a ring with a semantic colour
/// (green ≥ 70, amber 40–69, red < 40) and a one-word label.
class HealthScoreGauge extends StatelessWidget {
  const HealthScoreGauge({
    super.key,
    required this.score,
    this.size = 104,
    this.showLabel = true,
  });

  /// 0–100 score; `null` renders an unknown (grey) ring.
  final int? score;

  final double size;
  final bool showLabel;

  static Color colorFor(int? score) {
    if (score == null) return Colors.grey;
    if (score >= 70) return AppColors.success;
    if (score >= 40) return AppColors.warning;
    return AppColors.danger;
  }

  static String labelFor(int? score) {
    if (score == null) return 'Unknown';
    if (score >= 70) return 'Good';
    if (score >= 40) return 'Moderate';
    return 'Poor';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = colorFor(score);
    final value = score == null ? 0.0 : (score! / 100).clamp(0.0, 1.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              backgroundColor: color.withValues(alpha: 0.15),
              color: color,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                score == null ? '—' : '$score',
                style: textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (showLabel)
                Text(
                  labelFor(score),
                  style: textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
