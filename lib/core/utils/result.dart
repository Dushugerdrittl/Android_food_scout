import '../errors/failure.dart';

/// Result/Either pattern for explicit error handling.
///
/// Every repository and use case returns `Result<T>` so UI layers are forced
/// to handle failures (offline, not-found, parse) instead of catching throws.
/// The error side is always an [AppFailure] subtype.
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  final T value;
  const Success(this.value);
}

class Failure<T> extends Result<T> {
  final AppFailure error;
  const Failure(this.error);
}