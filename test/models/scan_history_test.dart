import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/health_score.dart';
import 'package:scout_analysis/models/scan_history.dart';

void main() {
  final scanTime = DateTime.utc(2026, 8, 5, 10, 30);
  final scanHistory = ScanHistory(
    userId: '',
    barcode: '8901058000818',
    scanTime: scanTime,
    productName: 'Maggi 2 Minute Noodles Masala',
    image: 'https://example.com/maggi.png',
    healthScore: HealthScore(
      overallScore: 72,
      positives: ['High fibre content'],
      warnings: ['High sodium'],
      recommendations: ['Consume in moderation'],
    ),
  );

  test('ScanHistory JSON round-trips all 5 fields', () {
    final json = scanHistory.toJson();
    final decoded = ScanHistory.fromJson(json);

    expect(decoded, scanHistory, reason: 'fromJson(toJson(x)) must equal x');
    expect(json['barcode'], '8901058000818');
    expect(json['scanTime'], '2026-08-05T10:30:00.000Z');
    expect(json['productName'], 'Maggi 2 Minute Noodles Masala');
    expect(json['image'], 'https://example.com/maggi.png');
    expect((json['healthScore'] as Map)['overallScore'], 72);
  });

  test('ScanHistory defaults and supports copyWith', () {
    final minimal = ScanHistory(userId: '', barcode: '8901058000818', scanTime: scanTime);
    expect(minimal.productName, isNull);

    final updated = minimal.copyWith(productName: 'Maggi Noodles');
    expect(updated.productName, 'Maggi Noodles');
    expect(minimal.productName, isNull, reason: 'original unchanged');
  });

  test('ScanHistory equality is value-based and hash-code consistent', () {
    expect(scanHistory, ScanHistory.fromJson(scanHistory.toJson()));
    expect(
      scanHistory.hashCode,
      ScanHistory.fromJson(scanHistory.toJson()).hashCode,
    );
  });
}