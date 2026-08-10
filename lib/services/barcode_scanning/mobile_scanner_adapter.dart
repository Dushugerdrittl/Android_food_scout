import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'barcode_scan.dart';
import 'scanner_exception.dart';
import 'scanner_platform.dart';

/// [ScannerPlatform] backed by `mobile_scanner` (ML Kit / AVFoundation).
///
/// Owns the [MobileScannerController] and exposes a continuous, barcode-only
/// [barcodes] stream for the product formats Scout Analysis supports
/// (EAN-13, EAN-8, UPC-A, UPC-E, ITF-14, Code 128). Anything else (QR, Aztec,
/// …) is never returned by the platform because detection is restricted via
/// `formats` — a scan always yields a product barcode.
///
/// Deduplication and pause-on-success are **not** handled here; the
/// [BarcodeScannerService] layer owns that policy. This adapter is a thin
/// pass-through (ADR-15 vendor-wrapper rule).
///
/// **Permission handling:** mobile_scanner reports a denial through the
/// controller state (`value.error` with `permissionDenied`), *not* by
/// throwing from `start()`. [permissionStatus] maps that state to
/// [ScannerPermissionStatus], and [permissionStatusStream] emits on changes
/// (e.g. when the user returns from device settings after granting access).
class MobileScannerAdapter implements ScannerPlatform {
  MobileScannerAdapter() {
    _controller = MobileScannerController(
      autoStart: false,
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.normal,
      // Product-code symbologies only — "return barcode only".
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.itf14,
        BarcodeFormat.code128,
      ],
    );

    _subscription = _controller.barcodes.listen(
      _onBarcodeCapture,
      onError: (Object error) {
        _barcodesController.addError(
          error is MobileScannerException
              ? _toScannerException(error)
              : ScannerException('Barcode detection failed: $error'),
        );
      },
    );

    _lastPermissionStatus = permissionStatus;
    _controller.addListener(_onControllerStateChanged);
  }

  late final MobileScannerController _controller;
  final StreamController<BarcodeScan> _barcodesController =
      StreamController<BarcodeScan>.broadcast();
  final StreamController<ScannerPermissionStatus> _permissionStatusController =
      StreamController<ScannerPermissionStatus>.broadcast();
  StreamSubscription<BarcodeCapture>? _subscription;
  late ScannerPermissionStatus _lastPermissionStatus;

  void _onControllerStateChanged() {
    final status = permissionStatus;
    if (status == _lastPermissionStatus) {
      return;
    }
    _lastPermissionStatus = status;
    _permissionStatusController.add(status);
  }

  void _onBarcodeCapture(BarcodeCapture capture) {
    if (capture.barcodes.isEmpty) {
      return;
    }

    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) {
        continue;
      }

      _barcodesController.add(
        BarcodeScan(value: value, format: _mapFormat(barcode.format)),
      );
      return; // First readable barcode of the frame wins.
    }
  }

  @override
  Widget buildPreview() => MobileScanner(controller: _controller);

  @override
  Future<void> start() async {
    // mobile_scanner does not throw on permission denial — the denial lands
    // in the controller state and is surfaced via permissionStatus. Other
    // MobileScannerExceptions (e.g. disposed controller) are mapped.
    try {
      await _controller.start();
    } on MobileScannerException catch (error) {
      throw _toScannerException(error);
    }
  }

  @override
  Future<void> pause() => _controller.pause();

  @override
  Future<void> stop() => _controller.stop();

  @override
  Future<void> toggleTorch() => _controller.toggleTorch();

  @override
  Future<void> switchCamera() => _controller.switchCamera();

  @override
  Stream<BarcodeScan> get barcodes => _barcodesController.stream;

  @override
  ScannerPermissionStatus get permissionStatus {
    if (_controller.value.hasCameraPermission) {
      return ScannerPermissionStatus.authorized;
    }
    if (_controller.value.error?.errorCode ==
        MobileScannerErrorCode.permissionDenied) {
      return ScannerPermissionStatus.denied;
    }
    return ScannerPermissionStatus.undetermined;
  }

  @override
  Stream<ScannerPermissionStatus> get permissionStatusStream =>
      _permissionStatusController.stream;

  @override
  Future<void> dispose() async {
    _controller.removeListener(_onControllerStateChanged);
    await _subscription?.cancel();
    await _controller.dispose();
    await _permissionStatusController.close();
    await _barcodesController.close();
  }

  ScannerException _toScannerException(MobileScannerException error) {
    if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
      return const ScannerException.permissionDenied();
    }
    return ScannerException(
      'Camera failed: ${error.errorDetails?.message ?? error.errorCode.name}',
    );
  }

  BarcodeScanFormat _mapFormat(BarcodeFormat format) {
    switch (format) {
      case BarcodeFormat.ean13:
        return BarcodeScanFormat.ean13;
      case BarcodeFormat.ean8:
        return BarcodeScanFormat.ean8;
      case BarcodeFormat.upcA:
        return BarcodeScanFormat.upcA;
      case BarcodeFormat.upcE:
        return BarcodeScanFormat.upcE;
      case BarcodeFormat.itf14:
        return BarcodeScanFormat.itf14;
      case BarcodeFormat.code128:
        return BarcodeScanFormat.code128;
      default:
        return BarcodeScanFormat.unknown;
    }
  }
}