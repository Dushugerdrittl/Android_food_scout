import 'package:flutter/material.dart';

/// Brand color tokens for Scout Analysis.
///
/// Material 3 derives the full [ColorScheme] from [seed] via
/// `ColorScheme.fromSeed` in `app_theme.dart`; these tokens are the
/// hand-picked brand anchors plus semantic colors. Prefer scheme roles
/// (`Theme.of(context).colorScheme.*`) in widgets for theme-aware colors.
abstract final class AppColors {
  AppColors._();

  /// Brand seed — a fresh food-health green (Indian-market-friendly).
  static const Color seed = Color(0xFF2E7D32);

  /// Brand green anchors, used in gradients and brand surfaces.
  static const Color primary = Color(0xFF2E7D32);
  static const Color primaryDark = Color(0xFF1B5E20);
  static const Color primaryLight = Color(0xFF4CAF50);

  /// App background tint (light mode; dark mode uses the scheme surface).
  static const Color background = Color(0xFFF6F8F6);

  /// Semantic colors (theme-agnostic by design).
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);
}
