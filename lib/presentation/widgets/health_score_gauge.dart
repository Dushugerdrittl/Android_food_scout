import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Circular health-score gauge rendered as an animated arc.
///
/// Displays the 0–100 score as a ring with a semantic colour
/// (green ≥ 70, amber 40–69, red < 40) and a one-word label.
/// The arc animates from 0 to the target score on every render
/// via a [TweenAnimationBuilder] + [CustomPainter].
class HealthScoreGauge extends StatelessWidget {
  const HealthScoreGauge({
    super.key,
    required this.score,
    this.size = 104,
    this.showLabel = true,
    this.animate = true,
  });

  /// 0–100 score; `null` renders an unknown (grey) ring.
  final int? score;

  final double size;
  final bool showLabel;
  final bool animate;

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
    final target = score == null ? 0.0 : (score! / 100).clamp(0.0, 1.0);
    const double strokeWidth = 9;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated arc
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: target),
            duration: animate
                ? const Duration(milliseconds: 900)
                : Duration.zero,
            curve: Curves.easeOut,
            builder: (_, value, _) {
              return CustomPaint(
                size: Size.square(size),
                painter: _GaugePainter(
                  progress: value,
                  strokeWidth: strokeWidth,
                  backgroundColor: color.withValues(alpha: 0.15),
                  color: color,
                ),
              );
            },
          ),
          // Center label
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

/// Paints a rounded, sweep-style arc for the health score ring.
class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.progress,
    required this.strokeWidth,
    required this.backgroundColor,
    required this.color,
  });

  final double progress; // 0..1
  final double strokeWidth;
  final Color backgroundColor;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    // Background track (full circle).
    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    // Animated progress arc.
    final progressPaint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final startAngle = -math.pi / 2;
    final sweepAngle = math.pi * 2 * progress;

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) {
    return old.progress != progress ||
        old.strokeWidth != strokeWidth ||
        old.backgroundColor != backgroundColor ||
        old.color != color;
  }
}
