/// NOVA ultra-processing groups.
///
/// The NOVA classification system categorises foods by the extent and
/// purpose of industrial processing. Used by Food Scout to flag
/// ultra-processed products that should be consumed sparingly.
enum NovaGroup {
  /// Unprocessed or minimally processed foods (Nova 1).
  /// Examples: fresh fruit, vegetables, grains, eggs, plain yogurt.
  minimallyProcessed,

  /// Processed culinary ingredients (Nova 2).
  /// Examples: olive oil, butter, sugar, salt, broth.
  culinaryIngredients,

  /// Processed foods (Nova 3).
  /// Examples: canned beans, fermented dairy, freshly baked bread.
  processed,

  /// Ultra-processed foods (Nova 4).
  /// Examples: soft drinks, packaged snacks, instant noodles, chicken nuggets.
  ultraProcessed,

  /// Unknown / not classified.
  unknown,
}

/// Numeric representation of [NovaGroup] for serialization.
extension NovaGroupValue on NovaGroup {
  /// Integer mapping matching the NOVA classification (1-4), 0 = unknown.
  int get value => switch (this) {
        NovaGroup.minimallyProcessed => 1,
        NovaGroup.culinaryIngredients => 2,
        NovaGroup.processed => 3,
        NovaGroup.ultraProcessed => 4,
        NovaGroup.unknown => 0,
      };

  /// Human-readable label for UI display.
  String get label => switch (this) {
        NovaGroup.minimallyProcessed => 'Minimally Processed',
        NovaGroup.culinaryIngredients => 'Culinary Ingredients',
        NovaGroup.processed => 'Processed',
        NovaGroup.ultraProcessed => 'Ultra-Processed',
        NovaGroup.unknown => 'Unknown',
      };

  /// Whether this group represents ultra-processed foods (Nova 4).
  bool get isUltraProcessed => this == NovaGroup.ultraProcessed;
}