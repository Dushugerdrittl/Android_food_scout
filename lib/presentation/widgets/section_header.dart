import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

/// Section heading with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: textTheme.titleMedium),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
        if (actionLabel != null && onAction == null)
          Text(
            actionLabel!,
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// Vertical space used between sections on list screens.
class SectionSpacer extends StatelessWidget {
  const SectionSpacer({super.key, this.height = AppSpacing.lg});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}
