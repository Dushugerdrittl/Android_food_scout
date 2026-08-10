import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/nutrition.dart';

void main() {
  final nutrition = Nutrition(
    calories: 371,
    protein: 8.6,
    fat: 15.3,
    saturatedFat: 7.1,
    carbohydrates: 61.1,
    sugar: 5.2,
    fiber: 2.9,
    sodium: 1320,
    servingSize: '100 g',
  );

  test('Nutrition JSON round-trips all 9 fields', () {
    final json = nutrition.toJson();
    final decoded = Nutrition.fromJson(json);

    expect(decoded, nutrition, reason: 'fromJson(toJson(x)) must equal x');
    expect(json['calories'], 371);
    expect(json['protein'], 8.6);
    expect(json['fat'], 15.3);
    expect(json['saturatedFat'], 7.1);
    expect(json['carbohydrates'], 61.1);
    expect(json['sugar'], 5.2);
    expect(json['fiber'], 2.9);
    expect(json['sodium'], 1320);
    expect(json['servingSize'], '100 g');
  });

  test('Nutrition defaults to empty values and supports copyWith', () {
    final minimal = Nutrition();
    expect(minimal.calories, isNull);

    final updated = minimal.copyWith(calories: 100, servingSize: '1 bowl');
    expect(updated.calories, 100);
    expect(updated.servingSize, '1 bowl');
    expect(minimal.calories, isNull, reason: 'original unchanged');
  });

  test('Nutrition equality is value-based and hash-code consistent', () {
    expect(nutrition, Nutrition.fromJson(nutrition.toJson()));
    expect(nutrition.hashCode, Nutrition.fromJson(nutrition.toJson()).hashCode);
  });
}