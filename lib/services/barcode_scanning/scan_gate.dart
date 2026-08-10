import 'barcode_scan.dart';

/// Suppresses duplicate scans of the same barcode.
///
/// The camera reports the same barcode on many consecutive frames. [tryAccept]
/// accepts a value only if it differs from the last delivered one or a
/// [gracePeriod] has elapsed since the same value was last delivered — this
/// lets a user deliberately re-scan the same product later.
class ScanGate {
  ScanGate({this.gracePeriod = const Duration(seconds: 2)});

  /// Minimum time between deliveries of the *same* barcode value.
  final Duration gracePeriod;

  String? _lastValue;
  DateTime? _lastAcceptedAt;

  DateTime _now() => DateTime.now();

  /// Returns `true` and records [scan] as delivered when it should be
  /// emitted, `false` when it is a duplicate to be suppressed.
  bool tryAccept(BarcodeScan scan) {
    final value = scan.value.trim();
    if (value.isEmpty) {
      return false;
    }

    final now = _now();
    final sameAsLast = value == _lastValue;
    final graceElapsed =
        _lastAcceptedAt == null || now.difference(_lastAcceptedAt!) >= gracePeriod;

    if (sameAsLast && !graceElapsed) {
      return false;
    }

    _lastValue = value;
    _lastAcceptedAt = now;
    return true;
  }

  /// Clears remembered state so the next scan of any value is accepted.
  void reset() {
    _lastValue = null;
    _lastAcceptedAt = null;
  }

  /// The most recent accepted value (useful for pause-on-success checks).
  String? get lastValue => _lastValue;
}