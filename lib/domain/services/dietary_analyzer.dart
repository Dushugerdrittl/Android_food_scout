import '../../models/ingredient.dart';
import '../../models/nutrition.dart';
import '../../models/product.dart';
import '../../shared/enums/dietary_preference.dart';
import '../../shared/enums/nova_group.dart';
import '../entities/dietary_tag.dart';

/// Deterministic, rule-based dietary & allergen assessment for a [Product].
///
/// Computes a [DietaryTag] from the product's ingredient list and nutrition
/// panel: which dietary preferences it satisfies (vegan, gluten-free, palm-oil
/// free, ...), which allergens it contains, high-risk additive E-codes, and a
/// NOVA ultra-processing group. The computed tag is cached alongside the
/// product so filtering works fully offline.
///
/// This is a consumer-education heuristic -- never a medical diagnosis; always
/// verify against the label.
class DietaryAnalyzer {
  const DietaryAnalyzer();

  /// Computes the dietary assessment for [product].
  DietaryTag analyze(Product product) {
    final names = _ingredientNames(product.ingredients);
    final ids = _ingredientIds(product.ingredients);
    final categoryText = (product.categories ?? const [])
        .map((c) => c.toLowerCase())
        .join(' ');

    final highRiskAdditives = _extractHighRisk(names, ids);
    final allergens = _extractAllergens(names);
    final nova = _novaGroup(
      ingredientCount: names.length,
      ingredientText: names.join(' '),
      categoryText: categoryText,
    );
    final flags = _dietaryFlags(
      names: names,
      nutrition: product.nutrition,
      categoryText: categoryText,
    );

    return DietaryTag(
      novaGroup: nova,
      dietaryFlags: flags,
      allergens: allergens,
      highRiskAdditives: highRiskAdditives,
    );
  }

  static List<String> _ingredientNames(List<Ingredient>? ingredients) =>
      (ingredients ?? const [])
          .map((i) => i.name)
          .where((n) => n.trim().isNotEmpty)
          .toList();

  static List<String> _ingredientIds(List<Ingredient>? ingredients) =>
      (ingredients ?? const [])
          .map((i) => i.id)
          .where((n) => n.trim().isNotEmpty)
          .toList();

  // --- High-risk additive E-codes -------------------------------------
  static final RegExp _eNumber =
      RegExp(r'\bE\s?\d{3}[a-z]?\b', caseSensitive: false);

  /// E-codes advisory to avoid (FSSAI / EFSA guidance for children and
  /// long-term health).
  static const Set<String> _highRiskCodes = {
    'E102', 'E104', 'E110', 'E122', 'E124', 'E129',
    'E211', 'E220', 'E223', 'E224', 'E320', 'E321',
    'E407', 'E621', 'E951', 'E952',
  };

  /// Names that directly signal a high-risk additive.
  static const Map<String, String> _highRiskNameToCode = {
    'tartrazine': 'E102',
    'quinoline yellow': 'E104',
    'sunset yellow': 'E110',
    'azorubine': 'E122',
    'ponceau': 'E124',
    'allura red': 'E129',
    'sodium benzoate': 'E211',
    'sulphur dioxide': 'E220',
    'sodium metabisulphite': 'E223',
    'potassium metabisulphite': 'E224',
    'butylated hydroxyanisole': 'E320',
    'butylated hydroxytoluene': 'E321',
    'monosodium glutamate': 'E621',
    'aspartame': 'E951',
    'acesulfame': 'E952',
  };

  List<String> _extractHighRisk(List<String> names, List<String> ids) {
    final found = <String>[];
    for (final id in ids) {
      final code = _canonicalCode(id);
      if (code != null && _highRiskCodes.contains(code)) {
        found.add(code);
      }
    }
    for (final name in names) {
      final lower = name.toLowerCase();
      final match = _eNumber.firstMatch(lower);
      if (match != null) {
        final raw = match.group(0)!.replaceAll(RegExp(r'\s'), '').toUpperCase();
        final code = raw.startsWith('E') ? raw : 'E$raw';
        if (_highRiskCodes.contains(code)) {
          found.add(code);
        }
      }
      for (final entry in _highRiskNameToCode.entries) {
        if (lower.contains(entry.key)) {
          found.add(entry.value);
        }
      }
    }
    final seen = <String>{};
    return [for (final code in found) if (seen.add(code)) code];
  }

  String? _canonicalCode(String raw) {
    final trimmed = raw.trim().toUpperCase();
    return RegExp(r'\bE\d{3}[A-Z]?\b').firstMatch(trimmed)?.group(0);
  }

  // --- Allergen detection ---------------------------------------------
  /// Maps a substring found in an ingredient name to a canonical allergen.
  static const Map<String, String> _allergenMarkers = {
    'gluten': 'gluten', 'wheat': 'gluten', 'barley': 'gluten', 'rye': 'gluten',
    'milk': 'dairy', 'cheese': 'dairy', 'butter': 'dairy', 'cream': 'dairy',
    'whey': 'dairy',
    'soy': 'soy', 'soya': 'soy',
    'almond': 'tree nut', 'cashew': 'tree nut', 'walnut': 'tree nut',
    'hazelnut': 'tree nut', 'pecan': 'tree nut', 'pistachio': 'tree nut',
    'peanut': 'peanut', 'groundnut': 'peanut',
    'egg': 'egg',
    'fish': 'fish',
    'shrimp': 'shellfish', 'crab': 'shellfish', 'prawn': 'shellfish',
    'lobster': 'shellfish',
  };

  List<String> _extractAllergens(List<String> names) {
    final found = <String>[];
    for (final name in names) {
      final lower = name.toLowerCase();
      // Whole-word matches avoid false positives (e.g. 'eggplant' vs 'egg').
      for (final entry in _allergenMarkers.entries) {
        final key = entry.key;
        final safeMatch = lower == key ||
            lower.startsWith('$key ') ||
            lower.contains(' $key ') ||
            lower.endsWith(' $key');
        if (safeMatch) {
          found.add(entry.value);
        }
      }
    }
    return found.toSet().toList();
  }

  // --- NOVA ultra-processing classification ----------------------------
  static const List<String> _ultraProcessedCategoryCues = [
    'instant noodle', 'soft drink', 'soda', 'biscuit', 'cookie', 'snack',
    'breakfast cereal', 'chicken nugget', 'drink mix', 'chocolate bar',
    'candy', 'sugary breakfast', 'bakery snack', 'juice drink',
  ];

  static const List<String> _ultraProcessedIngredientCues = [
    'emulsifier', 'colour', 'colourant', 'flavour', 'flavouring',
    'sweetener', 'maltodextrin', 'hydrogenated', 'stabiliser', 'thickener',
    'humectant', 'preservative',
  ];

  static const List<String> _culinaryIngredientCues = [
    'cooking oil', 'vegetable oil', 'olive oil', 'butter', 'sugar',
    'table salt', 'salt', 'flour', 'vinegar', 'honey',
  ];

  NovaGroup _novaGroup({
    required int ingredientCount,
    required String ingredientText,
    required String categoryText,
  }) {
    final lowerText = '$categoryText $ingredientText'.toLowerCase();
    final hasUltraCategory =
        _ultraProcessedCategoryCues.any((c) => lowerText.contains(c));
    final hasUltraIngredient =
        _ultraProcessedIngredientCues.any((c) => lowerText.contains(c));
    final isCulinaryIngredient =
        _culinaryIngredientCues.any((c) => lowerText.contains(c));

    if (hasUltraCategory ||
        (ingredientCount >= 8 && hasUltraIngredient)) {
      return NovaGroup.ultraProcessed;
    }
    // Single-substance pantry staples (Nova 2). Only when the product is a
    // bare ingredient, not a multi-ingredient recipe.
    if (isCulinaryIngredient && ingredientCount <= 1) {
      return NovaGroup.culinaryIngredients;
    }
    if (ingredientCount >= 6 || hasUltraIngredient) {
      return NovaGroup.processed;
    }
    return NovaGroup.minimallyProcessed;
  }

  // --- Dietary preference flags ----------------------------------------
  static const List<String> _animalDerived = [
    'meat', 'chicken', 'mutton', 'pork', 'beef', 'fish', 'shrimp', 'prawn',
    'egg', 'milk', 'cheese', 'butter', 'cream', 'whey', 'yogurt', 'yoghurt',
    'gelatin', 'gelatine', 'honey', 'lard', 'ghee',
  ];

  static const List<String> _majorProtein = [
    'chicken', 'mutton', 'pork', 'beef', 'fish', 'shrimp', 'prawn', 'meat',
  ];

  Set<DietaryPreference> _dietaryFlags({
    required List<String> names,
    required Nutrition? nutrition,
    required String categoryText,
  }) {
    final text = '${names.join(' ')} $categoryText'.toLowerCase();
    final flags = <DietaryPreference>{};

    final isVegan = !_animalDerived.any((m) => text.contains(m));
    final isVegetarian = !_majorProtein.any((m) => text.contains(m));
    final isGlutenFree =
        !['wheat', 'barley', 'rye', 'gluten', 'malt'].any((m) => text.contains(m));
    final isPalmOilFree =
        !['palm oil', 'palmolein', 'palm kernel'].any((m) => text.contains(m));
    final isNutFree = !['almond', 'cashew', 'walnut', 'hazelnut', 'pecan',
            'pistachio', 'peanut', 'groundnut']
        .any((m) => text.contains(m));
    final isDairyFree = !['milk', 'cheese', 'butter', 'cream', 'whey', 'ghee']
        .any((m) => text.contains(m));
    final isSoyFree = !['soy', 'soya'].any((m) => text.contains(m));
    final isNoAddedSugar = !['sugar', 'sucrose', 'glucose syrup',
            'high fructose', 'maltodextrin', 'sweetener', 'fructose']
        .any((m) => text.contains(m));
    final isAlcoholFree = !['alcohol', 'ethanol', 'wine', 'beer', 'brandy']
        .any((m) => text.contains(m));
    final isShellfishFree = !['shrimp', 'prawn', 'crab', 'lobster']
        .any((m) => text.contains(m));

    if (isVegan) flags.add(DietaryPreference.vegan);
    if (isVegetarian) flags.add(DietaryPreference.vegetarian);
    if (isGlutenFree) flags.add(DietaryPreference.glutenFree);
    if (isPalmOilFree) flags.add(DietaryPreference.palmOilFree);
    if (isNutFree) flags.add(DietaryPreference.nutFree);
    if (isDairyFree) flags.add(DietaryPreference.dairyFree);
    if (isSoyFree) flags.add(DietaryPreference.soyFree);
    if (isNoAddedSugar) flags.add(DietaryPreference.noAddedSugar);
    if (isAlcoholFree) flags.add(DietaryPreference.alcoholFree);
    if (isShellfishFree) flags.add(DietaryPreference.shellfishFree);

    final sodium = nutrition?.sodium;
    if (sodium != null && sodium <= 120) {
      flags.add(DietaryPreference.lowSodium);
    }

    return flags;
  }
}
