import 'package:dio/dio.dart';

import '../../core/errors/failure.dart';
import '../../core/network/api_exceptions.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/nutrition.dart';
import '../../models/product.dart';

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
class OpenFoodFactsProvider implements ProductDataProvider {
  OpenFoodFactsProvider(this._dio);

  static const String baseUrl = 'https://world.openfoodfacts.org';

  final Dio _dio;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v2/product/${Uri.encodeComponent(barcode)}.json',
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        return const Failure(
          ParseFailure('Unexpected response shape from Open Food Facts'),
        );
      }
      // OFF reports `status: 0` and no product payload for unregistered codes.
      final productJson = data['product'];
      if (data['status'] != 1 || productJson is! Map<String, dynamic>) {
        return Failure(
          NotFoundFailure('Product $barcode not found on Open Food Facts'),
        );
      }
      return Success(_mapProduct(barcode, productJson));
    } on DioException catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cgi/search.pl',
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
          results.add(_mapProduct(code, item));
        }
      }
      return Success(results);
    } on DioException catch (e) {
      return Failure(_mapError(e));
    }
  }

  // ── Mapping ────────────────────────────────────────────────────────────

  Product _mapProduct(String barcode, Map<String, dynamic> json) {
    final name = _firstNonEmpty(
          json,
          ['product_name', 'product_name_en', 'generic_name'],
        ) ??
        barcode;
    return Product(
      barcode: barcode,
      name: name,
      brand: _firstNonEmpty(json, ['brands']),
      imageUrl: _firstNonEmpty(
        json,
        ['image_front_url', 'image_url', 'image_small_url'],
      ),
      ingredients: _mapIngredients(json),
      nutrition: _mapNutrition(json),
      categories: _mapTags(json['categories_tags']),
      country: _firstTag(json['countries_tags']),
      createdAt: _parseDateTime(
        json['created_datetime'] ?? json['created_t'],
      ),
      updatedAt: _parseDateTime(
        json['last_modified_datetime'] ?? json['last_modified_t'],
      ),
    );
  }

  /// Ingredients from the structured `ingredients[]` array (label order),
  /// falling back to the human-readable `ingredients_text` split on commas.
  List<String>? _mapIngredients(Map<String, dynamic> json) {
    final rawList = json['ingredients'];
    if (rawList is List && rawList.isNotEmpty) {
      final texts = <String>[];
      for (final item in rawList) {
        if (item is Map && item['text'] is String) {
          texts.add(item['text'] as String);
        }
      }
      if (texts.isNotEmpty) return texts;
    }
    final text = json['ingredients_text'];
    if (text is String && text.trim().isNotEmpty) {
      return text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return null;
  }

  Nutrition? _mapNutrition(Map<String, dynamic> json) {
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
  List<String>? _mapTags(dynamic value) {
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

  String? _firstTag(dynamic value) {
    final tags = _mapTags(value);
    return tags == null || tags.isEmpty ? null : tags.first;
  }

  String _stripLanguagePrefix(String tag) {
    final index = tag.indexOf(':');
    return index == -1 ? tag : tag.substring(index + 1);
  }

  String? _firstNonEmpty(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
  }

  /// OFF sends both ISO-8601 strings (`created_datetime`) and epoch seconds
  /// (`created_t`). Normalizes both to UTC.
  DateTime? _parseDateTime(dynamic value) {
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

  // ── Error mapping ──────────────────────────────────────────────────────

  /// Maps the normalized [ApiException] (attached to `DioException.error` by
  /// the client's `ErrorNormalizingInterceptor`) to the matching [AppFailure].
  AppFailure _mapError(DioException e) {
    final error = e.error;
    if (error is NetworkException) {
      return NetworkFailure(error.message);
    }
    if (error is TimeoutException) {
      return NetworkFailure(error.message);
    }
    if (error is ApiException) {
      if (error.statusCode == 404 || error.statusCode == 410) {
        return NotFoundFailure(error.message);
      }
      return ServerFailure(error.message);
    }
    // Defensive fallback when normalization hasn't run (bare Dio client).
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.unknown) {
      return NetworkFailure(e.message ?? 'Network error');
    }
    return ServerFailure(e.message ?? 'Server error');
  }
}