import 'package:flutter/material.dart';

/// Elevation shadows for cards, sheets and floating surfaces.
abstract final class AppShadows {
  AppShadows._();

  /// Soft, low-elevation shadow for cards and list tiles.
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  /// Floating-surface shadow (sheets, FABs, popovers).
  static const List<BoxShadow> floating = [
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
