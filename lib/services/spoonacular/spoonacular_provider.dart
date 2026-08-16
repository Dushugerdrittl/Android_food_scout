import 'package:dio/dio.dart';

import '../../core/errors/failure.dart';
import '../../core/logging.dart';
import '../../core/network/dio_error_mapper.dart';
import '../../core/network/dio_interceptors.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/ingredient.dart';
import '../../models/product.dart';
import '../../shared/enums/ingredient_source.dart';
import '../../shared/enums/ingredient_status.dart';

/// Spoonacular implementation of [ProductDataProvider] — an optional, keyed
/// fallback behind Open Food Facts.
///
/// `GET https://api.spoonacular.com/food/products/upc/{barcode}` — lookup by
/// UPC/EAN. Free tier: 150 points/day, ~1 point per lookup.
///
/// ⚠️ Coverage caveat: Spoonacular's product catalog is largely derived from
/// Open Food Facts (the response `credits` names openfoodfacts.org), so the
/// marginal coverage over the OFF provider is small. It is kept as a cheap
/// extra fallback for codes OFF's own API rejects.
///
/// Nutrition values on this endpoint are **per serving with no serving
/// weight**, so they cannot be normalized to the per-100g [Nutrition]
/// contract and are intentionally left null — wrong nutrition is worse than
/// none for a health-scoring app. Name, brand, image, and ingredients still
/// resolve.
class SpoonacularProvider implements ProductDataProvider {
  SpoonacularProvider(this._dio, {required this.apiKey, this.noRetry = false, AppLogger? logger})
      : _logger = logger ?? AppLogger(category: 'Spoonacular');

  static const String baseUrl = 'https://api.spoonacular.com';

  final String apiKey;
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
        '/food/products/upc/${Uri.encodeComponent(barcode)}',
        options: _requestOptions(),
        queryParameters: {'apiKey': apiKey},
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        ctx.warn('Unexpected response shape');
        return const Failure(
          ParseFailure('Unexpected response shape from Spoonacular'),
        );
      }
      final title = data['title'];
      if (title is! String || title.trim().isEmpty) {
        ctx.success('not found');
        return Failure(
          NotFoundFailure('Product $barcode not found on Spoonacular'),
        );
      }
      ctx.success('found');
      return Success(_mapProduct(barcode, data));
    } on DioException catch (e) {
      ctx.error('network error', error: e);
      return Failure(mapDioError(e));
    }
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    // Product search results expose a Spoonacular id, not a barcode — skipped
    // so search results stay scannable/cacheable by EAN-13 (Product.barcode).
    return const Success(<Product>[]);
  }

  Product _mapProduct(String barcode, Map<String, dynamic> json) {
    return Product(
      barcode: barcode,
      name: json['title'] as String,
      brand: _mapBrands(json['brands']),
      imageUrl: json['image'] as String?,
      ingredients: _mapIngredients(json['ingredients']),
    );
  }

  /// Spoonacular returns `brands` as either a string or a list.
  String? _mapBrands(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value;
    if (value is List) {
      final brands = value
          .whereType<String>()
          .map((brand) => brand.trim())
          .where((brand) => brand.isNotEmpty)
          .toList();
      return brands.isEmpty ? null : brands.join(', ');
    }
    return null;
  }

  List<Ingredient>? _mapIngredients(dynamic value) {
    if (value is! List) return null;
    final ingredients = <Ingredient>[];
    for (final item in value) {
      if (item is Map<String, dynamic>) {
        final name = item['name'];
        if (name is String && name.trim().isNotEmpty) {
          ingredients.add(
            Ingredient(
              id: name.trim(),
              name: name.trim(),
              status: IngredientStatus.available,
              source: IngredientSource.externalApi,
            ),
          );
        }
      }
    }
    return ingredients.isEmpty ? null : ingredients;
  }

  /// Request options for this provider. Chain links pass `noRetry: true` so a
  /// dead source fails fast instead of burning retry backoff per link.
  Options _requestOptions() =>
      noRetry ? Options(extra: {RetryInterceptor.noRetryKey: true}) : Options();

  @override
  Future<bool> isHealthy() async => true;
}
