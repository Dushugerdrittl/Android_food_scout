/// Spacing and radius tokens for consistent layouts.
///
/// Prefer these constants over ad-hoc numbers so spacing and rounding stay
/// uniform across features (blueprint: `theme/app_spacing.dart`).
abstract final class AppSpacing {
  AppSpacing._();

  // ── Spacing scale ───────────────────────────────────────────────────
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  // ── Radius scale ────────────────────────────────────────────────────
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusPill = 999;
}
