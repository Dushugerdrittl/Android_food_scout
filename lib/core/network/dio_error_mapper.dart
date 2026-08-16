import 'package:dio/dio.dart';

import '../errors/failure.dart';
import 'api_exceptions.dart';

/// Maps a [DioException] to the matching [AppFailure].
///
/// Prefers the normalized [ApiException] attached to `DioException.error` by
/// the client's `ErrorNormalizingInterceptor`; falls back to defensive
/// type/status-code checks for bare Dio clients (tests, ad-hoc clients).
///
/// Shared by every product-data provider so the mapping lives in one place —
/// a single 404/410 → [NotFoundFailure] rule across Open Food Facts,
/// Spoonacular, and UPCItemDB.
AppFailure mapDioError(DioException e) {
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
  final statusCode = e.response?.statusCode;
  if (statusCode == 404 || statusCode == 410) {
    return NotFoundFailure(e.message ?? 'Not found');
  }
  return ServerFailure(e.message ?? 'Server error');
}
