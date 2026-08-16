import 'dart:async';

/// Circuit breaker state.
enum CircuitState {
  /// Normal operation — requests pass through.
  closed,

  /// Provider is failing; requests fail fast without hitting the network.
  open,

  /// Cooldown elapsed; a single test request is allowed to probe health.
  halfOpen,
}

/// Simple circuit breaker per provider.
///
/// Transitions:
/// - CLOSED → OPEN: after [failureThreshold] consecutive errors
/// - OPEN → HALF_OPEN: after [resetTimeout] cooldown
/// - HALF_OPEN → CLOSED: on success
/// - HALF_OPEN → OPEN: on failure
///
/// Thread-safe via single-threaded async execution (Dart event loop).
class CircuitBreaker {
  CircuitBreaker({
    required this.name,
    this.failureThreshold = 5,
    this.resetTimeout = const Duration(seconds: 30),
  });

  final String name;
  final int failureThreshold;
  final Duration resetTimeout;

  CircuitState _state = CircuitState.closed;
  int _consecutiveFailures = 0;
  DateTime? _openedAt;

  /// Current state (read-only).
  CircuitState get state => _state;

  /// Whether requests should be allowed through.
  bool get allowsRequests {
    switch (_state) {
      case CircuitState.closed:
        return true;
      case CircuitState.open:
        if (_openedAt != null &&
            DateTime.now().toUtc().difference(_openedAt!) >= resetTimeout) {
          _state = CircuitState.halfOpen;
          return true; // allow one probe
        }
        return false;
      case CircuitState.halfOpen:
        return true; // single probe allowed
    }
  }

  /// Records a successful request.
  void recordSuccess() {
    if (_state == CircuitState.halfOpen) {
      _state = CircuitState.closed;
    }
    _consecutiveFailures = 0;
  }

  /// Records a failed request.
  void recordFailure() {
    _consecutiveFailures++;
    if (_state == CircuitState.halfOpen ||
        _consecutiveFailures >= failureThreshold) {
      _state = CircuitState.open;
      _openedAt = DateTime.now().toUtc();
    }
  }

  /// Manual reset (e.g. for tests or admin action).
  void reset() {
    _state = CircuitState.closed;
    _consecutiveFailures = 0;
    _openedAt = null;
  }

  /// Executes [action] if the circuit allows; otherwise fails fast.
  ///
  /// On success, calls [onSuccess] (optional) and records success.
  /// On failure, calls [onFailure] (optional) and records failure.
  Future<T> execute<T>(
    Future<T> Function() action, {
    void Function()? onSuccess,
    void Function(Object error)? onFailure,
  }) async {
    if (!allowsRequests) {
      throw CircuitOpenException(name);
    }
    try {
      final result = await action();
      recordSuccess();
      onSuccess?.call();
      return result;
    } catch (e) {
      recordFailure();
      onFailure?.call(e);
      rethrow;
    }
  }
}

/// Thrown when a request is rejected because the circuit is open.
class CircuitOpenException implements Exception {
  CircuitOpenException(this.providerName);

  final String providerName;

  @override
  String toString() => 'CircuitOpenException: $providerName circuit is open';
}