import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/theme/app_theme.dart';

double _contrastRatio(Color first, Color second) {
  final firstLuminance = first.computeLuminance();
  final secondLuminance = second.computeLuminance();
  final lighter = firstLuminance > secondLuminance
      ? firstLuminance
      : secondLuminance;
  final darker = firstLuminance > secondLuminance
      ? secondLuminance
      : firstLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    test('$name theme keeps primary and body text contrast accessible', () {
      final scheme = theme.colorScheme;

      expect(
        _contrastRatio(scheme.primary, scheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.surface, scheme.onSurface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        theme.inputDecorationTheme.hintStyle?.color,
        scheme.onSurfaceVariant,
      );
    });
  }
}
