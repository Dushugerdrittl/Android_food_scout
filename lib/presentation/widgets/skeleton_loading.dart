import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

/// A shimmering gradient overlay for a whole loading section.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool? _motionAllowed;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motionAllowed = !MediaQuery.of(context).disableAnimations;
    if (_motionAllowed == motionAllowed) return;
    _motionAllowed = motionAllowed;
    if (motionAllowed) {
      _controller.repeat(
        min: -2,
        max: 2,
        period: const Duration(milliseconds: 1400),
      );
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;

    final colors = Theme.of(context).colorScheme;
    final base = colors.onSurface.withValues(alpha: 0.12);
    final highlight = colors.onSurface.withValues(alpha: 0.24);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) {
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final x = _controller.value * bounds.width;
              final width = bounds.width * 0.3;
              return LinearGradient(
                colors: [base, highlight, base],
                stops: const [0.25, 0.5, 0.75],
                tileMode: TileMode.clamp,
                transform: _SlideGradientTransform(x - width),
              ).createShader(bounds);
            },
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Slides a gradient across a shader bounds.
class _SlideGradientTransform extends GradientTransform {
  const _SlideGradientTransform(this.offsetX);

  final double offsetX;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final width = bounds.width * 0.3;
    return Matrix4.identity()
      ..setEntry(0, 3, offsetX)
      ..setEntry(3, 3, width);
  }
}

/// A static placeholder surface. A surrounding [Shimmer] animates the whole
/// loading section with one ticker instead of one ticker per placeholder.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = AppSpacing.radiusMd,
    this.color,
  });

  final double? width;
  final double? height;
  final double borderRadius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Skeleton placeholder for a single scan-history list tile.
class ScanHistoryTileSkeleton extends StatelessWidget {
  const ScanHistoryTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const double imageSize = 56;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        leading: ShimmerBox(
          width: imageSize,
          height: imageSize,
          borderRadius: AppSpacing.radiusSm,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: double.infinity, height: 14, borderRadius: 4),
            const SizedBox(height: 4),
            ShimmerBox(width: 120, height: 14, borderRadius: 4),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ShimmerBox(width: 160, height: 14, borderRadius: 4),
        ),
        trailing: ShimmerBox(
          width: 40,
          height: 40,
          borderRadius: AppSpacing.radiusPill,
        ),
      ),
    );
  }
}

/// Skeleton placeholder for the Product Detail view — header image, title,
/// brand, info chips, health gauge and nutrition rows.
class ProductDetailSkeleton extends StatelessWidget {
  const ProductDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          // Hero image placeholder
          const ShimmerBox(
            width: double.infinity,
            height: 240,
            borderRadius: 0,
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + brand
                ShimmerBox(width: double.infinity, height: 20, borderRadius: 4),
                const SizedBox(height: AppSpacing.xs),
                ShimmerBox(width: 180, height: 18, borderRadius: 4),
                const SizedBox(height: AppSpacing.sm),

                // Info chips
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: List.generate(
                    3,
                    (_) => ShimmerBox(
                      width: 96,
                      height: 28,
                      borderRadius: AppSpacing.radiusPill,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Health gauge
                Align(
                  alignment: Alignment.center,
                  child: ShimmerBox(
                    width: 120,
                    height: 120,
                    borderRadius: AppSpacing.radiusPill,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Nutrition section header
                ShimmerBox(width: 140, height: 18, borderRadius: 4),
                const SizedBox(height: AppSpacing.sm),

                // Nutrition rows
                ...List.generate(
                  8,
                  (_) => Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerBox(width: 100, height: 14, borderRadius: 4),
                        ShimmerBox(width: 64, height: 14, borderRadius: 4),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
