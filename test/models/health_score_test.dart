import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/health_score.dart';

void main() {
  final healthScore = HealthScore(
    overallScore: 72,
    positives: [
      'High fibre content (2.9 g per 100 g)',
      'No artificial sweeteners',
    ],
    warnings: [
      'High sodium (1320 mg per 100 g)',
      'Contains palm oil',
    ],
    recommendations: [
      'Consume in moderation',
      'Pair with fresh vegetables',
    ],
  );

  test('HealthScore JSON round-trips all 4 fields', () {
    final json = healthScore.toJson();
    final decoded = HealthScore.fromJson(json);

    expect(decoded, healthScore, reason: 'fromJson(toJson(x)) must equal x');
    expect(json['overallScore'], 72);
    expect(json['positives'], hasLength(2));
    expect(json['warnings'], hasLength(2));
    expect(json['recommendations'], hasLength(2));
  });

  test('HealthScore defaults and supports copyWith', () {
    final minimal = HealthScore();
    expect(minimal.overallScore, isNull);

    final updated = minimal.copyWith(overallScore: 55);
    expect(updated.overallScore, 55);
    expect(minimal.overallScore, isNull, reason: 'original unchanged');
  });

  test('HealthScore equality is value-based and hash-code consistent', () {
    expect(healthScore, HealthScore.fromJson(healthScore.toJson()));
    expect(
      healthScore.hashCode,
      HealthScore.fromJson(healthScore.toJson()).hashCode,
    );
  });
}