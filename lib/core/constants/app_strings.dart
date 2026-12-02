/// Centralised user-facing strings (English defaults; Hindi in phase 2).
abstract final class AppStrings {
  static const String appName = 'Scout Analysis';
  static const String tagline = 'Know what you eat';
  static const String scanning = 'Scanning…';
  static const String productNotFound = 'Product not found';
  static const String noInternet = 'No internet connection';
  static const String retry = 'Retry';
  static const String addScan = 'Scan a barcode to begin';
  static const String preparing = 'Preparing your pantry…';
  static const String somethingWentWrong = 'Something went wrong';
  static const String errorFallbackSubtitle =
      'This screen ran into an unexpected error. You can go back and keep using Scout.';

  /// Licences & attributions — source data and licence texts.
  static const String openFoodFactsUrl = 'https://world.openfoodfacts.org';
  static const String openFoodFactsDataUrl = 'https://world.openfoodfacts.org/data';
  static const String odbLicenseUrl = 'http://opendatacommons.org/licenses/odbl/1-0/';
  static const String ccBySaUrl = 'https://creativecommons.org/licenses/by-sa/3.0/';
}