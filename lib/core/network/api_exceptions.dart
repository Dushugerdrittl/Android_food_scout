/// Reusable exception hierarchy for the API/HTTP layer.
///
/// Every networking/data-source failure surfaces as an [ApiException] (or one
/// of its subtypes) so callers catch a single family while still
/// distinguishing:
///
/// - [NetworkException] — connectivity failures (no internet, DNS, connection
///   refused/reset, invalid TLS certificate)
/// - [TimeoutException] — connect / receive / send timeouts
/// - [ApiException]     — generic HTTP error response (4xx / 5xx, etc.)
/// - [ParsingException] — malformed / undecodable response body
/// - [UnknownException] — anything unclassified (cancel, unexpected SDK error)
///
/// The base [ApiException] is concrete and directly instantiable — it doubles
/// as the generic API error (e.g. a non-2xx response) carrying an optional
/// [ApiException.statusCode].
///
/// Note: [TimeoutException] intentionally shadows `dart:async.TimeoutException`
/// within libraries that import this file — use it only for API-layer timeouts.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.cause});

  /// Human-readable description of the failure.
  final String message;

  /// HTTP status code when the failure came from a real response.
  final int? statusCode;

  /// Underlying error/exception that triggered this failure, if any.
  final Object? cause;

  /// True for 5xx responses — transient, safe to retry.
  bool get isServerError => (statusCode ?? 0) >= 500;

  /// True for 4xx responses — permanent, do not retry.
  bool get isClientError {
    final code = statusCode;
    return code != null && code >= 400 && code < 500;
  }

  @override
  String toString() {
    final code = statusCode == null ? '' : ' (HTTP $statusCode)';
    return '$runtimeType: $message$code';
  }
}

/// Connectivity-level API failure: no internet, DNS resolution, connection
/// refused/reset, or invalid TLS certificate.
class NetworkException extends ApiException {
  const NetworkException(super.message, {super.statusCode, super.cause});
}

/// An API request exceeded its connect / receive / send timeout.
class TimeoutException extends ApiException {
  const TimeoutException(super.message, {super.statusCode, super.cause});
}

/// A response body could not be decoded / deserialized into the expected
/// shape (malformed JSON, schema drift, missing fields).
class ParsingException extends ApiException {
  const ParsingException(super.message, {super.statusCode, super.cause});
}

/// Anything unclassified: request cancellation, unexpected SDK/plumbing errors,
/// or failure modes without a more specific [ApiException] subtype.
class UnknownException extends ApiException {
  const UnknownException(super.message, {super.statusCode, super.cause});
}