/// Typed, UI-ready state for a network-backed operation.
///
/// Drives screens without ad-hoc booleans/flags so presentation can render
/// exactly one state at a time:
/// - [initial] — nothing requested yet (idle / pre-search).
/// - [loading] — request in flight.
/// - [success] — resolved with data.
/// - [notFound] — request completed but no matching data (e.g. unknown barcode).
/// - [serverError] — request failed (network, 5xx, parse, …).
enum NetworkState {
  initial,
  loading,
  success,
  notFound,
  serverError,
}

/// A single network request result pairing a [NetworkState] with optional data.
///
/// [data] is populated for [success]; [message] carries a user-friendly reason
/// for [serverError] / [notFound]. Generic over [T] so it can represent search
/// results, product detail, or any other fetch.
class NetworkResult<T> {
  const NetworkResult.success(this.data)
      : state = NetworkState.success,
        message = null;

  const NetworkResult.notFound({this.message})
      : state = NetworkState.notFound,
        data = null;

  const NetworkResult.error(this.message)
      : state = NetworkState.serverError,
        data = null;

  const NetworkResult.initial()
      : state = NetworkState.initial,
        data = null,
        message = null;

  const NetworkResult.loading()
      : state = NetworkState.loading,
        data = null,
        message = null;

  final NetworkState state;
  final T? data;
  final String? message;

  bool get isLoading => state == NetworkState.loading;
  bool get hasData => data != null;
}