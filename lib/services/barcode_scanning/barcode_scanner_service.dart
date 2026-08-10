import 'dart:async';

import 'package:flutter/widgets.dart';

import 'barcode_scan.dart';
import 'scan_gate.dart';
import 'scanner_platform.dart';

/// Application-level barcode scanner policy, independent of any vendor SDK.
///
/// Wraps a [ScannerPlatform] and enforces the UX contract:
/// 1. **Continuous scanning** — the platform keeps delivering frames; the
///    stream stays open until [dispose].
/// 2. **Duplicate suppression** — the same barcode reported on consecutive
///    frames is delivered once (see [ScanGate.gracePeriod]).
/// 3. **Pause on success** — after a successful read the camera is paused
///    automatically so the UI can act (e.g. navigate to product detail);
///    call [resume] to keep scanning, [reset] clears the dedupe memory so the
///    same product can be re-scanned immediately.
/// 4. **Return barcode only** — payloads are [BarcodeScan] values with no
///    image or geometry.
///
/// Flashlight ([toggleTorch]) and camera switching ([switchCamera]) are
/// exposed pass-through for the scanner toolbar.
class BarcodeScannerService {
  BarcodeScannerService(this._platform, {ScanGate? gate})
      : _gate = gate ?? ScanGate() {
    _subscription = _platform.barcodes.listen(
      _onBarcodeScan,
      onError: (Object error, StackTrace stackTrace) {
        _scansController.addError(error, stackTrace);
      },
    );
  }

  final ScannerPlatform _platform;
  final ScanGate _gate;
  final StreamController<BarcodeScan> _scansController =
      StreamController<BarcodeScan>.broadcast();
  StreamSubscription<BarcodeScan>? _subscription;

  bool _paused = false;

  /// Stream of deduplicated, accepted barcode scans.
  Stream<BarcodeScan> get scans => _scansController.stream;

  /// The current camera permission state.
  ///
  /// Starts as [ScannerPermissionStatus.undetermined] and transitions to
  /// `authorized` or `denied` after the first [start]. Never throws.
  ScannerPermissionStatus get permissionStatus => _platform.permissionStatus;

  /// Emits whenever the camera permission state changes.
  ///
  /// Use this to gracefully recover from a denial: show a recovery message
  /// when [permissionStatus] becomes `denied`, then listen for
  /// [ScannerPermissionStatus.authorized] after the user returns from device
  /// settings and call [start] again.
  Stream<ScannerPermissionStatus> get permissionStatusStream =>
      _platform.permissionStatusStream;

  /// Whether scanning is currently paused (after a successful read).
  bool get isPaused => _paused;

  /// Builds the live camera preview widget (continuous camera feed).
  ///
  /// The widget is just the preview; scanning policy flows through [scans].
  Widget get preview => _platform.buildPreview();

  /// Starts (or resumes) scanning. Idempotent while already running —
  /// the platform's own start is a no-op when the camera is active.
  ///
  /// Never throws on a permission denial; the denial is reported through
  /// [permissionStatus] / [permissionStatusStream] instead.
  Future<void> start() async {
    await _platform.start();
    _paused = false;
  }

  /// Pauses the camera feed. Detection stops until [resume] is called.
  Future<void> pause() async {
    await _platform.pause();
    _paused = true;
  }

  /// Resumes scanning after a pause and clears the dedupe memory so the
  /// same barcode can be scanned again.
  Future<void> resume() async {
    _gate.reset();
    _paused = false;
    await _platform.start();
  }

  /// Clears dedupe memory without touching the camera.
  void reset() => _gate.reset();

  /// Toggles the torch.
  Future<void> toggleTorch() => _platform.toggleTorch();

  /// Switches between front and back cameras.
  Future<void> switchCamera() => _platform.switchCamera();

  void _onBarcodeScan(BarcodeScan scan) {
    // Pause-on-success: accept the first distinct barcode, then freeze the
    // camera so the UI can present the result without further interference.
    if (_gate.tryAccept(scan)) {
      _scansController.add(scan);
      unawaited(_platform.pause());
      _paused = true;
    }
  }

  /// Releases platform resources.
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _scansController.close();
    await _platform.dispose();
  }
}