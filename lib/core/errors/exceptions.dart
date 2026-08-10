/// Low-level exceptions thrown by datasources before mapping to [Failure].
///
/// Kept separate from the domain [Failure] hierarchy so data-layer code
/// can throw narrowly-typed exceptions that repositories translate.
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class ServerException extends AppException {
  const ServerException(super.message, {this.statusCode});
  final int? statusCode;
}

class CacheException extends AppException {
  const CacheException(super.message);
}

class ParseException extends AppException {
  const ParseException(super.message);
}

class ValidationException extends AppException {
  const ValidationException(super.message);
}

class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

class VisionException extends AppException {
  const VisionException(super.message);
}

class AuthException extends AppException {
  const AuthException(super.message);
}

class FirestoreException extends AppException {
  const FirestoreException(super.message);
}

/// Firebase Storage (upload/download) failure.
class StorageException extends AppException {
  const StorageException(super.message);
}

/// Firebase App Check attestation failure.
class AppCheckException extends AppException {
  const AppCheckException(super.message);
}

class UnknownException extends AppException {
  const UnknownException(super.message);
}
