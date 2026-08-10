import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

/// Product packaging image with a graceful placeholder fallback.
///
/// Handles null/empty URLs and network errors so the product layout never
/// breaks — the placeholder shows a neutral food icon instead.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = AppSpacing.radiusMd,
    this.fit = BoxFit.cover,
  });

  /// Remote image URL; `null`/empty shows the placeholder.
  final String? imageUrl;

  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);

    Widget placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: radius,
      ),
      child: Icon(
        Icons.shopping_basket_outlined,
        size: 40,
        color: scheme.outline,
      ),
    );

    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        imageUrl!,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => placeholder,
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
    );
  }
}
