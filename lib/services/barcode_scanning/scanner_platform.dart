import 'package:flutter/widgets.dart';

import 'barcode_scan.dart';

/// Vendor-free camera permission state.
enum ScannerPermissionStatus {
  /// Permission has not been requested yet.
  undetermined,

  /// Camera access is granted.
  authorized,

  /// The user denied camera access.
  ///
  /// Re-requesting is not possible programmatically; recovery is via the
  /// device settings. Listen to [BarcodeScannerService.permissionDenied] to
  /// react when the user returns to the app after granting access.
  denied,
}

/// Vendor-agnostic contract for the barcode camera platform.
///
/// Adapters (e.g. [MobileScannerAdapter]) map a specific SDK onto this
/// interface, so presentation code never imports a vendor package
/// (ADR-15 vendor-wrapper rule).
abstract class ScannerPlatform {
  /// Builds the live camera preview widget.
  ///
  /// The preview is continuous: the platform keeps delivering barcode frames
  /// until [stop] is called. The service layer handles deduplication and
  /// pause-on-success so the platform itself is trivial.
  Widget buildPreview();

  /// Starts or resumes the camera and barcode detection.
  ///
  /// A permission request is triggered on the first call. **This method must
  /// not throw when permission is denied** — the denial is reflected in
  /// [permissionStatus] (and the [permissionStatusStream]) so higher layers
  /// can recover gracefully.
  Future<void> start();

  /// Pauses detection without releasing the camera.
  Future<void> pause();

  /// Stops the camera and releases the session.
  Future<void> stop();

  /// Toggles torch (flashlight) on/off where supported.
  Future<void> toggleTorch();

  /// Switches between front and back cameras where available.
  Future<void> switchCamera();

  /// Stream of detected barcodes (product formats only).
  Stream<BarcodeScan> get barcodes;

  /// The current camera permission state, reliable even after a [start]
  /// failure or when the user returns from device settings.
  ScannerPermissionStatus get permissionStatus;

  /// Emits whenever [permissionStatus] changes (e.g. from `undetermined` to
  /// `authorized`, or `denied` after the user returns from settings.
  Stream<ScannerPermissionStatus> get permissionStatusStream;

  /// Releases all platform resources.
  Future<void> dispose();
}