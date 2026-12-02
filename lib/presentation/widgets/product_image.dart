import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

/// Product packaging image with a graceful placeholder fallback.
///
/// Handles null/empty URLs and network errors so the product layout never
/// breaks — the placeholder shows a neutral food icon instead.
///
/// When [aspectRatio] is provided the widget enforces a fixed aspect
/// ratio (ideal for hero banners on the Product Detail screen) so the
/// image container maintains consistent proportions across devices.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = AppSpacing.radiusMd,
    this.fit = BoxFit.cover,
    this.aspectRatio,
    this.placeholderIcon,
    this.cacheWidth,
  });

  /// Remote image URL; `null`/empty shows the placeholder.
  final String? imageUrl;

  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;
  final double? aspectRatio;
  final IconData? placeholderIcon;

  /// Optional decode width (CSS px) for downscaling. Pass a value ~3x the
  /// rendered size (e.g. `56 * 3` for a 56dp tile, `1080` for a hero) so the
  /// full-res image isn't held in memory — cheaper decode -> smoother lists.
  final int? cacheWidth;

  /// Builds the placeholder so it can be reused for the null/empty branch and
  /// the network error branch without duplication.
  Widget _placeholderFallback(BuildContext context) {
    return _Placeholder(
      scheme: Theme.of(context).colorScheme,
      radius: BorderRadius.circular(borderRadius),
      icon: placeholderIcon,
      width: width,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);

    final Widget image = (imageUrl == null || imageUrl!.trim().isEmpty)
        ? _placeholderFallback(context)
        : RepaintBoundary(
            child: ClipRRect(
              borderRadius: radius,
              child: Image.network(
                imageUrl!,
                width: width,
                height: height,
                fit: fit,
                // Downscale to ~3x device size so the full image never has to
                // stay resident at native resolution — drastically cheaper
                // decode -> instant thumbnails while scrolling. The hero uses
                // the optional [cacheWidth] override (e.g. 1080).
                cacheWidth: cacheWidth,
                // Smoothly fade to full opacity once the frame is decoded
                // instead of popping in (feels more fluid on high-refresh).
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    child: child,
                  );
                },
                errorBuilder: (context, error, stackTrace) =>
                    _placeholderFallback(context),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    width: width,
                    height: height,
                    color: scheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
              ),
            ),
          );

    // Constrain inside an aspect-ratio box when requested (e.g. hero).
    if (aspectRatio != null) {
      return AspectRatio(aspectRatio: aspectRatio!, child: image);
    }

    return image;
  }
}

/// Vector placeholder shown when no image URL exists.
class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.scheme,
    required this.radius,
    required this.icon,
    this.width,
    this.height,
  });

  final ColorScheme scheme;
  final BorderRadius radius;
  final IconData? icon;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: radius,
      ),
      child: Icon(
        icon ?? Icons.shopping_basket_outlined,
        size: 40,
        color: scheme.outline,
      ),
    );
  }
}
