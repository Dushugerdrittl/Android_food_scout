import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Part 2: Tracks recently scanned products for comparison feature.
///
/// Stores the last scanned product so users can quickly compare it with
/// the current product they're viewing.
final recentScansProvider = StateNotifierProvider<RecentScansNotifier, List<String>>((ref) {
  return RecentScansNotifier();
});

class RecentScansNotifier extends StateNotifier<List<String>> {
  RecentScansNotifier() : super([]);

  /// Record a newly scanned product barcode.
  void recordScan(String barcode) {
    // Avoid duplicates at the front; keep the last 5 scans.
    final newState = [barcode, ...state.where((b) => b != barcode)].take(5).toList();
    state = newState;
  }

  /// Get the most recent scan (the one before the current one).
  String? getPreviousScan() {
    return state.length > 1 ? state[1] : null;
  }
}
