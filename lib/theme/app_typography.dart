import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App typography — Mukta (Latin + Devanagari) via google_fonts.
///
/// Mukta covers both scripts, so English and Hindi UI share one family
/// (many Indian food labels are bilingual). google_fonts falls back to the
/// platform font when offline or when runtime fetching is disabled (tests).
abstract final class AppTypography {
  AppTypography._();

  /// Builds the app [TextTheme] on top of the Material 3 defaults for given [brightness].
  static TextTheme build([Brightness brightness = Brightness.light]) {
    final base = ThemeData(brightness: brightness).textTheme;
    final mukta = GoogleFonts.muktaTextTheme(base);
    return mukta.copyWith(
      displayLarge:
          mukta.displayLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      displayMedium: mukta.displayMedium?.copyWith(fontWeight: FontWeight.w700),
      displaySmall: mukta.displaySmall?.copyWith(fontWeight: FontWeight.w700),
      headlineLarge: mukta.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
      headlineMedium: mukta.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
      headlineSmall: mukta.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: mukta.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: mukta.titleMedium?.copyWith(fontWeight: FontWeight.w500),
      bodyLarge: mukta.bodyLarge?.copyWith(fontWeight: FontWeight.w400),
      bodyMedium: mukta.bodyMedium?.copyWith(fontWeight: FontWeight.w400),
      labelLarge: mukta.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
