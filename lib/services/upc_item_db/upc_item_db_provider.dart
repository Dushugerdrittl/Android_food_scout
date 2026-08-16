import 'package:dio/dio.dart';

import '../../core/errors/failure.dart';
import '../../core/logging.dart';
import '../../core/network/dio_error_mapper.dart';
import '../../core/network/dio_interceptors.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/product.dart';

/// UPCItemDB implementation of [ProductDataProvider] — a keyless, last-resort
/// coverage source.
///
/// Uses the free trial lookup endpoint:
/// `GET https://api.upcitemdb.com/prod/trial/lookup?upc={barcode}`
///
/// The payload carries name/brand/description/category/images **only** — no
/// nutrition or ingredients — so this provider intentionally fills the
/// identity fields and leaves the rest null. It sits last in the lookup
/// chain so a rich product (OFF/Spoonacular) is never replaced by this thin
/// record.
///
/// ⚠️ Trial tier is rate-limited (~100 requests/day per IP; throttles quickly
/// when hit in bursts) and has occasionally served stale rows via its CDN.
/// Two safeguards exist: the [ChainedProductDataProvider] treats this provider
/// as *best-effort* (its errors never surface), and [lookupBarcode] rejects
/// any row whose `ean`/`upc` does not match the queried code. Production apps
/// with many users should seed Firestore (`products/{barcode}`) instead.
class UpcItemDbProvider implements ProductDataProvider {
  UpcItemDbProvider(this._dio, {this.noRetry = false, AppLogger? logger})
      : _logger = logger ?? AppLogger(category: 'UPCItemDB');

  static const String baseUrl = 'https://api.upcitemdb.com/prod/trial';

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
        '/lookup',
        options: _requestOptions(),
        queryParameters: {'upc': barcode},
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        ctx.warn('Unexpected response shape');
        return const Failure(
          ParseFailure('Unexpected response shape from UPCItemDB'),
        );
      }
      final items = data['items'];
      if (items is! List || items.isEmpty) {
        ctx.success('not found');
        return Failure(
          NotFoundFailure('Product $barcode not found on UPCItemDB'),
        );
      }
      final item = items.first;
      if (item is! Map<String, dynamic>) {
        ctx.warn('Unexpected item shape');
        return const Failure(
          ParseFailure('Unexpected item shape from UPCItemDB'),
        );
      }
      // Integrity guard: the trial tier has occasionally served stale/wrong
      // rows (CDN edge cache). Never trust a row whose ean/upc does not match
      // the queried code — treat it as a miss.
      if (!_matchesRequestedBarcode(barcode, item['ean'], item['upc'])) {
        ctx.warn('Barcode mismatch');
        return Failure(
          NotFoundFailure('Product $barcode not found on UPCItemDB'),
        );
      }
      ctx.success('found');
      return Success(_mapProduct(barcode, item));
    } on DioException catch (e) {
      ctx.error('network error', error: e);
      return Failure(mapDioError(e));
    }
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    // The trial tier exposes barcode lookup only — no free text search.
    return const Success(<Product>[]);
  }

  /// True when the returned row's `ean` (13-digit) or `upc` (12-digit) matches
  /// the queried [barcode] after normalizing leading zeros (a UPC-A becomes
  /// the EAN-13 with a leading 0). 12↔13 digit pairs therefore match.
  bool _matchesRequestedBarcode(String barcode, dynamic ean, dynamic upc) {
    final wanted = _normalize(barcode);
    return _normalize(ean?.toString() ?? '') == wanted ||
        _normalize(upc?.toString() ?? '') == wanted;
  }

  String _normalize(String code) => code.replaceFirst(RegExp(r'^0+'), '');

  Product _mapProduct(String barcode, Map<String, dynamic> json) {
    final images = json['images'];
    return Product(
      barcode: barcode,
      name:
          _firstNonEmpty(json, const ['title', 'description']) ??
          'Unknown product',
      brand: json['brand'] as String?,
      imageUrl: images is List && images.isNotEmpty && images.first is String
          ? images.first as String
          : null,
      categories: _splitCategory(json['category'] as String?),
    );
  }

  /// Splits the `Food > Beverages > Juice` hierarchy into display tags.
  List<String>? _splitCategory(String? category) {
    if (category == null) return null;
    final parts = category
        .split('>')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts;
  }

  String? _firstNonEmpty(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
  }

  /// Request options for this provider. Chain links pass `noRetry: true` so a
  /// dead source fails fast instead of burning retry backoff per link.
  Options _requestOptions() =>
      noRetry ? Options(extra: {RetryInterceptor.noRetryKey: true}) : Options();

  @override
  Future<bool> isHealthy() async => true;
}
