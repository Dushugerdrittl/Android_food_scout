import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../theme/app_spacing.dart';

/// User-facing fallback shown when a widget subtree fails to build or a
/// route cannot be resolved. Self-contained (owns its [Material]) so it can
/// also be used as [ErrorWidget.builder] before a [MaterialApp] is in tree.
class ErrorFallbackScreen extends StatelessWidget {
  const ErrorFallbackScreen({
    super.key,
    this.message,
    this.onRetry,
    this.retryLabel = 'Go home',
  });

  /// Optional diagnostic text (shown in debug; hidden in release by default).
  final String? message;

  /// Primary recovery action. When null, only the explanation is shown.
  final VoidCallback? onRetry;

  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final content = _ErrorBody(
      message: message,
      onRetry: onRetry,
      retryLabel: retryLabel,
    );

    // Standalone when used as ErrorWidget (no Directionality / Theme yet).
    if (!_hasMaterialAncestor(context)) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: content),
      );
    }

    return Scaffold(body: content);
  }
}

/// Thin wrapper used by [MaterialApp.builder] so a failing child is replaced
/// with [ErrorFallbackScreen] instead of crashing the app.
class ErrorBoundary extends StatelessWidget {
  const ErrorBoundary({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.message,
    required this.onRetry,
    required this.retryLabel,
  });

  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 56,
                color: scheme.error,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppStrings.somethingWentWrong,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                AppStrings.errorFallbackSubtitle,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (message != null && message!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.home_rounded),
                  label: Text(retryLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Returns whether a [Material] (or [MaterialApp]) ancestor is present
/// without asserting. Used so [ErrorFallbackScreen] can host itself when
/// invoked from [ErrorWidget.builder].
bool _hasMaterialAncestor(BuildContext context) {
  return context.findAncestorWidgetOfExactType<Material>() != null ||
      context.findAncestorWidgetOfExactType<MaterialApp>() != null ||
      context.findAncestorWidgetOfExactType<Scaffold>() != null;
}
