import 'package:flutter/material.dart';

/// Global palette for Scout Analysis.
///
/// The app uses a single 60/30/10 balance for all surfaces and actions:
/// - 60% background: warm cream (light) / dark gray (dark)
/// - 30% containers: blush pink (light) / dark surface (dark)
/// - 10% primary accent: sage green (consistent across modes)
///
/// All text colors are optimized for WCAG AA contrast ratios in both light and dark modes.
abstract final class AppColors {
  AppColors._();

  // ── Light Mode ────────────────────────────────────────────
  static const Color background = Color(0xFFFFEEDC);
  static const Color surface = Color(0xFFFFCDD8);
  static const Color accent = Color(0xFFBCD484);

  static const Color seed = accent;
  static const Color primary = accent;
  static const Color primaryDark = Color(0xFF8EA763);
  static const Color primaryLight = Color(0xFFDDEAB0);

  // ── Dark Mode ────────────────────────────────────────────
  /// Dark mode background: very dark gray for reduced eye strain
  static const Color darkBackground = Color(0xFF121212);

  /// Dark mode surface: slightly lighter than background for layering
  static const Color darkSurface = Color(0xFF1E1E1E);

  /// Dark mode surface container: elevated surface for cards
  static const Color darkSurfaceContainer = Color(0xFF2C2C2C);

  /// Dark mode primary accent: lighter sage green for dark mode visibility
  static const Color darkAccent = Color(0xFFD5E8A8);

  /// Dark mode on-surface text: high contrast white/near-white for readability
  static const Color darkOnSurface = Color(0xFFFEFEFE);

  /// Dark mode on-surface variant: secondary text with sufficient contrast
  static const Color darkOnSurfaceVariant = Color(0xFFD0D0D0);

  // ── Semantic Colors (both modes) ────────────────────────
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFF9A825);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);

  // ── Dark Mode Semantic ────────────────────────
  static const Color darkSuccess = Color(0xFF66BB6A);
  static const Color darkWarning = Color(0xFFFFB74D);
  static const Color darkDanger = Color(0xFFEF5350);
  static const Color darkInfo = Color(0xFF42A5F5);
}
