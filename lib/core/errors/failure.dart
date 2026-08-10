/// Domain-level failure hierarchy. Every repository/use-case returns
/// an [AppFailure] subtype wrapped in a [Result] so presentation can map
/// to a single error-retry UI.
sealed class AppFailure {
  const AppFailure(this.message);

  /// User-facing message (localization-aware in later phases).
  final String message;
}

/// No internet / timeout / DNS failure.
class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

/// Downstream server error (Open Food Facts, Firebase, 5xx).
class ServerFailure extends AppFailure {
  const ServerFailure(super.message);
}

/// Local cache (Hive) read/write failure.
class CacheFailure extends AppFailure {
  const CacheFailure(super.message);
}

/// Response could not be parsed (schema drift / malformed payload).
class ParseFailure extends AppFailure {
  const ParseFailure(super.message);
}

/// Barcode or input failed validation (invalid EAN-13 checksum).
class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

/// Product/record not found.
class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message);
}

/// Camera / OCR permission or hardware error.
class VisionFailure extends AppFailure {
  const VisionFailure(super.message);
}

/// Firebase bootstrap failed (SDK misconfiguration, missing google-services).
class FirebaseInitFailure extends AppFailure {
  const FirebaseInitFailure(super.message);
}

/// Authentication failed (sign-in, sign-up, or sign-out).
class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

/// Cloud Firestore read/write/query failed.
class FirestoreFailure extends AppFailure {
  const FirestoreFailure(super.message);
}

/// Firebase Storage image upload/download failed.
class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

/// Firebase App Check attestation failed.
class AppCheckFailure extends AppFailure {
  const AppCheckFailure(super.message);
}

/// Unknown/unclassified error.
class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message);
}
