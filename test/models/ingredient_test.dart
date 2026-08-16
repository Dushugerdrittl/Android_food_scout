import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/shared/enums/ingredient_source.dart';
import 'package:scout_analysis/shared/enums/ingredient_status.dart';
import 'package:scout_analysis/shared/enums/verification_status.dart';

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
    status: IngredientStatus.available,
    source: IngredientSource.openFoodFacts,
    confidence: 0.95,
    lastUpdated: DateTime.utc(2026, 8, 5),
    verificationStatus: VerificationStatus.verified,
  );

  test('Ingredient JSON round-trips all fields', () {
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
    expect(json['status'], 'available');
    expect(json['source'], 'openFoodFacts');
    expect(json['confidence'], 0.95);
    expect(json['lastUpdated'], '2026-08-05T00:00:00.000Z');
    expect(json['verificationStatus'], 'verified');
  });

  test('Ingredient defaults and supports copyWith', () {
    final minimal = Ingredient(id: 'E100', name: 'Curcumin');
    expect(minimal.isAllergen, false);
    expect(minimal.status, IngredientStatus.unknown);
    expect(minimal.source, IngredientSource.unknown);
    expect(minimal.verificationStatus, VerificationStatus.unknown);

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