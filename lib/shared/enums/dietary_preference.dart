/// Dietary preference tags a user can filter products by.
///
/// These map to common consumer dietary restrictions and lifestyle choices
/// relevant to the Indian market. A product's [ProductDietaryInfo] is checked
/// against these to determine compatibility.
enum DietaryPreference {
  /// No animal products; suitable for vegans.
  vegan,

  /// Vegetarian but may contain dairy/egg products.
  vegetarian,

  /// No gluten-containing ingredients.
  glutenFree,

  /// No added palm oil.
  palmOilFree,

  /// No nuts or nut-derived ingredients.
  nutFree,

  /// No dairy products.
  dairyFree,

  /// No soy or soy-derived ingredients.
  soyFree,

  /// No added sugars or artificial sweeteners.
  noAddedSugar,

  /// Low sodium content (under regional threshold).
  lowSodium,

  /// Alcohol-free.
  alcoholFree,

  /// No shellfish or crustaceans.
  shellfishFree,

  /// Kosher certification.
  kosher,

  /// Halal certification.
  halal,
}