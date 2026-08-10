import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'barcode_scanner_service.dart';
import 'mobile_scanner_adapter.dart';
import 'scan_gate.dart';
import 'scanner_platform.dart';

/// Provides the camera platform adapter (mobile_scanner-backed).
///
/// Override this in tests with a fake [ScannerPlatform].
final scannerPlatformProvider = Provider<ScannerPlatform>((ref) {
  final platform = MobileScannerAdapter();

  // Release the camera when the provider container is disposed.
  ref.onDispose(platform.dispose);

  return platform;
});

/// Provides the application barcode scanner service.
///
/// Presentation code consumes this provider and never imports the vendor
/// package (ADR-15 vendor-wrapper rule).
final barcodeScannerServiceProvider = Provider<BarcodeScannerService>((ref) {
  final service = BarcodeScannerService(
    ref.watch(scannerPlatformProvider),
    gate: ScanGate(),
  );

  ref.onDispose(service.dispose);

  return service;
});

/// Emits camera permission changes (undetermined → authorized/denied).
///
/// UI subscribes to this to show the permission recovery view when the user
/// denies access, and to restart scanning once they return from settings with
/// permission granted.
final scannerPermissionStatusProvider =
    StreamProvider<ScannerPermissionStatus>((ref) {
  return ref.watch(scannerPlatformProvider).permissionStatusStream;
});