/// Risk classification for food additives from the Indian health perspective.
///
/// Maps an additive's E-code / name to a consumer-facing risk level.
/// `safe` / `moderate` / `avoid` align with FSSAI guidance and
/// international additive databases (Codex Alimentarius, EFSA).
enum AdditiveRisk {
  /// Generally recognised as safe in normal quantities (e.g. E330 citric acid).
  safe,

  /// Allowed but consumption should be monitored (e.g. E102 tartrazine).
  moderate,

  /// Advisory to avoid — potential allergen / hyperactive / carcinogenic
  /// concerns, especially for children (e.g. E211 sodium benzoate).
  avoid,

  /// Unknown additive code — cannot be verified offline.
  unknown;

  /// Human-readable label used by analytics events and UI badges.
  String get label => switch (this) {
        AdditiveRisk.safe => 'safe',
        AdditiveRisk.moderate => 'moderate',
        AdditiveRisk.avoid => 'avoid',
        AdditiveRisk.unknown => 'unknown',
      };
}