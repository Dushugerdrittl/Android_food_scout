import 'package:freezed_annotation/freezed_annotation.dart';

part 'health_score.freezed.dart';
part 'health_score.g.dart';

/// Immutable, JSON-serializable health-score model (shared cross-feature DTO).
///
/// Generated with Freezed + json_serializable (ADR-05):
/// - value equality via `==`/`hashCode`
/// - `copyWith` for non-destructive updates
/// - version-tolerant `fromJson`/`toJson`
///
/// `explicitToJson: true` keeps a clean JSON contract for nested values.
/// Holds the computed health assessment for a product — no scoring
/// calculations live here (those belong in feature/use-case logic).
@freezed
abstract class HealthScore with _$HealthScore {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory HealthScore({
    /// Overall health score (e.g. 0–100 scale).
    num? overallScore,

    /// Positive findings, e.g. 'High fibre content'.
    List<String>? positives,

    /// Warnings, e.g. 'High sodium (1320 mg per 100 g)'.
    List<String>? warnings,

    /// Actionable recommendations, e.g. 'Consume in moderation'.
    List<String>? recommendations,
  }) = _HealthScore;

  factory HealthScore.fromJson(Map<String, dynamic> json) =>
      _$HealthScoreFromJson(json);
}