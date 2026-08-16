import 'dart:isolate';

import 'package:dio/dio.dart';

import '../../core/errors/failure.dart';
import '../../core/logging.dart';
import '../../core/network/dio_config.dart';
import '../../core/network/dio_error_mapper.dart';
import '../../core/network/dio_interceptors.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/ingredient.dart';
import '../../models/nutrition.dart';
import '../../models/product.dart';
import '../../shared/enums/ingredient_source.dart';
import '../../shared/enums/ingredient_status.dart';
import '../../shared/enums/product_identification_status.dart';

/// Open Food Facts implementation of [ProductDataProvider].
///
/// Talks to the public OFF v2 API (`https://world.openfoodfacts.org`):
/// - `GET /api/v2/product/{barcode}.json` — single product lookup
/// - `GET /cgi/search.pl` — text search
///
/// Maps OFF JSON → the shared [Product] model:
///
/// | Product field | OFF source |
/// |---|---|
/// | `name` | `product_name` / `product_name_en` / `generic_name` |
/// | `brand` | `brands` |
/// | `imageUrl` | `image_front_url` → `image_url` → `image_small_url` |
/// | `ingredients` | `ingredients[]` `text`, else `ingredients_text` split on commas |
/// | `categories` | `categories_tags` (language prefix stripped) |
/// | `country` | first `countries_tags` (language prefix stripped) |
/// | `nutrition` | `nutriments` (`*_100g` values; sodium g→mg; `serving_size`) |
/// | `createdAt` / `updatedAt` | `created_datetime` / `last_modified_datetime` |
///
/// Missing products (OFF `status: 0`, HTTP 404/410) surface as
/// [NotFoundFailure]. Network/timeout errors → [NetworkFailure]. Downstream
/// 5xx → [ServerFailure]. Unmappable payloads → [ParseFailure].
///
/// Ingredient availability is tracked via:
/// - `Product.identificationStatus` — whether product was found
/// - `Product.ingredientSource` — primary source of ingredient data
/// - `Ingredient.status` — per-ingredient availability (available/missing/incomplete/unknown)
class OpenFoodFactsProvider implements ProductDataProvider {
  OpenFoodFactsProvider(this._dio, {this.noRetry = false, AppLogger? logger})
      : _logger = logger ?? AppLogger(category: 'OpenFoodFacts');

  static const String baseUrl = 'https://world.openfoodfacts.org';

  final Dio _dio;
  final AppLogger _logger;

  /// When true, requests opt out of the client's automatic retry (backoff) so
  /// a chain link fails fast and the next provider is tried promptly.
  final bool noRetry;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    final ctx = _logger.start('lookupBarcode', extra: {'barcode': barcode});
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v2/product/${Uri.encodeComponent(barcode)}.json',
        options: _requestOptions(),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        ctx.warn('Unexpected response shape');
        return const Failure(
          ParseFailure('Unexpected response shape from Open Food Facts'),
        );
      }
      // OFF reports `status: 0` and no product payload for unregistered codes.
      final productJson = data['product'];
      if (data['status'] != 1 || productJson is! Map<String, dynamic>) {
        ctx.success('not found', extra: {'status': data['status']});
        return Failure(
          NotFoundFailure('Product $barcode not found on Open Food Facts'),
        );
      }

      ctx.success('found');
      final product = await Isolate.run(
        () => _mapProductInIsolate(_MapProductInput(barcode, productJson)),
      );
      return Success(product);
    } on DioException catch (e) {
      // A 404/410 simply means the barcode is not registered in Open Food
      // Facts — a normal, expected outcome, not an error. Log it at INFO so it
      // doesn't trigger the alarming ERROR-level box; only real network/server
      // failures are logged as errors.
      final statusCode = e.response?.statusCode;
      if (statusCode == 404 || statusCode == 410) {
        ctx.success('not found (HTTP $statusCode)');
      } else {
        ctx.error('network error', error: e);
      }
      return Failure(mapDioError(e));
    }
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cgi/search.pl',
        options: _requestOptions(),
        queryParameters: {
          'search_terms': query,
          'search_simple': '1',
          'action': 'process',
          'json': '1',
          'page_size': '20',
        },
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        return const Success(<Product>[]);
      }
      final rawProducts = data['products'];
      if (rawProducts is! List) {
        return const Success(<Product>[]);
      }
      final results = <Product>[];
      for (final item in rawProducts) {
        if (item is Map<String, dynamic>) {
          final code = item['code']?.toString() ?? '';
          results.add(
            await Isolate.run(
              () => _mapProductInIsolate(_MapProductInput(code, item)),
            ),
          );
        }
      }
      return Success(results);
    } on DioException catch (e) {
      return Failure(mapDioError(e));
    }
  }

  /// Request options for this provider. Chain links pass `noRetry: true` so a
  /// dead source fails fast instead of burning retry backoff per link.
  /// Also applies the chain-link timeout (6s) so a slow provider fails fast.
  Options _requestOptions() => Options(
    extra: noRetry ? {RetryInterceptor.noRetryKey: true} : null,
    receiveTimeout: DioConfig.chainLinkTimeout,
    sendTimeout: DioConfig.chainLinkTimeout,
  );

  @override
  Future<bool> isHealthy() async => true;
}

// ============================================================================
// Background isolate mapping — heavy JSON → model off the main thread
// ============================================================================

/// Input for the isolate mapping function.
class _MapProductInput {
  const _MapProductInput(this.barcode, this.productJson);
  final String barcode;
  final Map<String, dynamic> productJson;
}

/// Runs in a background isolate to map raw OFF JSON to [Product].
/// Must be a top-level/static function so it can be passed to [Isolate.run].
Product _mapProductInIsolate(_MapProductInput input) {
  return _OpenFoodFactsMapper._mapProduct(
    input.barcode,
    input.productJson,
  );
}

/// Pure mapping logic — no Dio, no logging, no async. Safe to run in any isolate.
class _OpenFoodFactsMapper {
  static Product _mapProduct(String barcode, Map<String, dynamic> json) {
    final name = _firstNonEmpty(json, [
      'product_name',
      'product_name_en',
      'generic_name',
    ]);
    final brand = json['brands'] as String?;
    final imageUrl = _firstNonEmpty(json, [
      'image_front_url',
      'image_url',
      'image_small_url',
    ]);
    final ingredients = _mapIngredients(json);
    final nutrition = _mapNutrition(json);
    final categories = _mapTags(json['categories_tags']);
    final country = _firstTag(json['countries_tags']);
    final createdAt = _parseDateTime(json['created_datetime'] ?? json['created_t']);
    final updatedAt = _parseDateTime(
      json['last_modified_datetime'] ?? json['last_modified_t'],
    );

    return Product(
      barcode: barcode,
      name: name ?? 'Unknown product',
      brand: brand,
      imageUrl: imageUrl,
      ingredients: ingredients,
      nutrition: nutrition,
      categories: categories,
      country: country,
      createdAt: createdAt,
      updatedAt: updatedAt,
      identificationStatus: ProductIdentificationStatus.found,
      ingredientSource: IngredientSource.openFoodFacts,
    );
  }

  static List<Ingredient>? _mapIngredients(Map<String, dynamic> json) {
    final rawList = json['ingredients'];
    if (rawList is List && rawList.isNotEmpty) {
      final items = <Ingredient>[];
      for (final item in rawList) {
        if (item is Map && item['text'] is String) {
          items.add(
            Ingredient(
              id: (item['id'] as String?) ?? (item['text'] as String),
              name: item['text'] as String,
              status: IngredientStatus.available,
              source: IngredientSource.openFoodFacts,
            ),
          );
        }
      }
      if (items.isNotEmpty) return items;
    }
    final text = json['ingredients_text'];
    if (text is String && text.trim().isNotEmpty) {
      return text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .map(
            (name) => Ingredient(
              id: name,
              name: name,
              status: IngredientStatus.available,
              source: IngredientSource.openFoodFacts,
            ),
          )
          .toList();
    }
    return null;
  }

  static Nutrition? _mapNutrition(Map<String, dynamic> json) {
    final n = json['nutriments'];
    if (n is! Map<String, dynamic>) return null;

    double? numValue(String key) {
      final value = n[key];
      return value is num ? value.toDouble() : null;
    }

    // OFF reports sodium in grams per 100 g; the model stores milligrams.
    final sodiumGrams = numValue('sodium_100g');
    final sodiumMg = sodiumGrams == null ? null : sodiumGrams * 1000;

    return Nutrition(
      calories: numValue('energy-kcal_100g') ?? numValue('energy-kcal_value'),
      protein: numValue('proteins_100g'),
      fat: numValue('fat_100g'),
      saturatedFat: numValue('saturated-fat_100g'),
      carbohydrates: numValue('carbohydrates_100g'),
      sugar: numValue('sugars_100g'),
      fiber: numValue('fiber_100g'),
      sodium: sodiumMg,
      servingSize: n['serving_size'] as String?,
    );
  }

  /// Strips the `en:`/`fr:` language prefix from OFF tag strings
  /// (`en:instant-noodles` → `instant-noodles`).
  static List<String>? _mapTags(dynamic value) {
    if (value is! List) return null;
    final tags = <String>[];
    for (final item in value) {
      if (item is String && item.isNotEmpty) {
        final stripped = _stripLanguagePrefix(item);
        if (stripped.isNotEmpty) tags.add(stripped);
      }
    }
    return tags.isEmpty ? null : tags;
  }

  static String? _firstTag(dynamic value) {
    final tags = _mapTags(value);
    return tags == null || tags.isEmpty ? null : tags.first;
  }

  static String _stripLanguagePrefix(String tag) {
    final index = tag.indexOf(':');
    return index == -1 ? tag : tag.substring(index + 1);
  }

  static String? _firstNonEmpty(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
  }

  /// OFF sends both ISO-8601 strings (`created_datetime`) and epoch seconds
  /// (`created_t`). Normalizes both to UTC.
  static DateTime? _parseDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toUtc();
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        (value * 1000).round(),
        isUtc: true,
      );
    }
    return null;
  }
}
