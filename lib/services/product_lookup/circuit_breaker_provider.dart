import '../../core/errors/failure.dart';
import '../../core/utils/circuit_breaker.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/product_data_provider.dart';
import '../../models/product.dart';

/// Wraps a [ProductDataProvider] with a [CircuitBreaker] so that
/// repeated failures trip the circuit and subsequent calls fail fast
/// without hammering the underlying provider.
///
/// When open, returns [NetworkFailure] with a circuit-open message.
/// The circuit transitions:
/// - CLOSED → OPEN after [failureThreshold] consecutive errors
/// - OPEN → HALF_OPEN after [resetTimeout]
/// - HALF_OPEN → CLOSED on success, OPEN on failure
class CircuitBreakerProvider implements ProductDataProvider {
  CircuitBreakerProvider({
    required this._delegate,
    required String name,
    int failureThreshold = 5,
    Duration resetTimeout = const Duration(seconds: 30),
  }) : _breaker = CircuitBreaker(
          name: name,
          failureThreshold: failureThreshold,
          resetTimeout: resetTimeout,
        );

  final ProductDataProvider _delegate;
  final CircuitBreaker _breaker;

  @override
  Future<Result<Product>> lookupBarcode(String barcode) async {
    try {
      return await _breaker.execute(
        () => _delegate.lookupBarcode(barcode),
      );
    } on CircuitOpenException catch (e) {
      return Failure(NetworkFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<Product>>> searchProduct(String query) async {
    try {
      return await _breaker.execute(
        () => _delegate.searchProduct(query),
      );
    } on CircuitOpenException catch (e) {
      return Failure(NetworkFailure(e.toString()));
    }
  }

  @override
  Future<bool> isHealthy() async {
    // Don't wrap health checks — we want to know if the underlying
    // provider is actually reachable, not what the circuit thinks.
    return _delegate.isHealthy();
  }

  /// Current circuit state (for debugging/metrics).
  CircuitState get circuitState => _breaker.state;

  /// Manually reset the circuit (e.g. for tests or admin action).
  void resetCircuit() => _breaker.reset();
}