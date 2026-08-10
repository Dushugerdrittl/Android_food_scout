import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';

void main() {
  final ingredient = Ingredient(
    id: 'E330',
    name: 'Citric acid',
    aliases: ['INS 330', 'Citric Acid Anhydrous'],
    description: 'Sour salt used as a preservative and flavour enhancer.',
    healthEffects: [
      'Generally recognized as safe (GRAS) in small quantities',
      'May irritate the stomach lining in high doses',
    ],
    riskLevel: 'low',
    isAllergen: false,
    references: [
      'https://www.fssai.gov.in/',
      'https://www.fao.org/food-additives/',
    ],
  );

  test('Ingredient JSON round-trips all 8 fields', () {
    final json = ingredient.toJson();
    final decoded = Ingredient.fromJson(json);

    expect(decoded, ingredient, reason: 'fromJson(toJson(x)) must equal x');
    expect(json['id'], 'E330');
    expect(json['name'], 'Citric acid');
    expect(json['aliases'], ['INS 330', 'Citric Acid Anhydrous']);
    expect(json['description'], isNotEmpty);
    expect(json['healthEffects'], hasLength(2));
    expect(json['riskLevel'], 'low');
    expect(json['isAllergen'], false);
    expect(json['references'], hasLength(2));
  });

  test('Ingredient defaults isAllergen to false and supports copyWith', () {
    final minimal = Ingredient(id: 'E100', name: 'Curcumin');
    expect(minimal.isAllergen, false);

    final flagged = minimal.copyWith(isAllergen: true);
    expect(flagged.isAllergen, true);
    expect(minimal.isAllergen, false, reason: 'original unchanged');
  });

  test('Ingredient equality is value-based and hash-code consistent', () {
    expect(ingredient, Ingredient.fromJson(ingredient.toJson()));
    expect(
      ingredient.hashCode,
      Ingredient.fromJson(ingredient.toJson()).hashCode,
    );
  });
}