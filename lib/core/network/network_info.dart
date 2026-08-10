import 'package:connectivity_plus/connectivity_plus.dart';

/// Thin connectivity wrapper so data-layer code can check for offline cache
/// fallback without importing `connectivity_plus` everywhere.
class NetworkInfo {
  final Connectivity _connectivity;

  NetworkInfo(this._connectivity);

  /// True when any non-none connectivity is present.
  Future<bool> get isConnected async {
    final results = await _connectivity.checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }
}