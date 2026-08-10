import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scan.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scanner_service.dart';
import 'package:scout_analysis/services/barcode_scanning/scanner_platform.dart';

class _FakeScannerPlatform implements ScannerPlatform {
  final _barcodesController = StreamController<BarcodeScan>.broadcast();
  final _permissionStatusController =
      StreamController<ScannerPermissionStatus>.broadcast();

  _FakeScannerPlatform({
    this.permissionStatus = ScannerPermissionStatus.undetermined,
  });

  @override
  ScannerPermissionStatus permissionStatus;

  int startCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;

  @override
  Widget buildPreview() => const SizedBox.shrink();

  @override
  Stream<BarcodeScan> get barcodes => _barcodesController.stream;

  @override
  Stream<ScannerPermissionStatus> get permissionStatusStream =>
      _permissionStatusController.stream;

  @override
  Future<void> start() async {
    startCalls++;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> switchCamera() async {}

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await _permissionStatusController.close();
    await _barcodesController.close();
  }

  void emitPermission(ScannerPermissionStatus status) {
    permissionStatus = status;
    _permissionStatusController.add(status);
  }
}

void main() {
  const ean = BarcodeScan(value: '8901058202540', format: BarcodeScanFormat.ean13);
  const anotherEan =
      BarcodeScan(value: '5901234123457', format: BarcodeScanFormat.ean13);

  group('BarcodeScannerService', () {
    test('emits a scan and pauses the camera on success', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      final seen = <BarcodeScan>[];
      final sub = service.scans.listen(seen.add);

      platform._barcodesController.add(ean);
      await Future<void>.delayed(Duration.zero);

      expect(seen, [ean]);
      expect(service.isPaused, isTrue);
      expect(platform.pauseCalls, 1);

      await sub.cancel();
      await service.dispose();
    });

    test('suppresses duplicate frames of the same barcode', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      final seen = <BarcodeScan>[];
      final sub = service.scans.listen(seen.add);

      platform._barcodesController.add(ean);
      await Future<void>.delayed(Duration.zero);
      platform._barcodesController.add(ean);
      await Future<void>.delayed(Duration.zero);

      expect(seen, [ean]);

      await sub.cancel();
      await service.dispose();
    });

    test('accepts a different barcode after a success', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      final seen = <BarcodeScan>[];
      final sub = service.scans.listen(seen.add);

      platform._barcodesController.add(ean);
      await Future<void>.delayed(Duration.zero);
      platform._barcodesController.add(anotherEan);
      await Future<void>.delayed(Duration.zero);

      expect(seen, [ean, anotherEan]);

      await sub.cancel();
      await service.dispose();
    });

    test('resume restarts the camera and clears dedupe memory', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      final seen = <BarcodeScan>[];
      final sub = service.scans.listen(seen.add);

      platform._barcodesController.add(ean);
      await Future<void>.delayed(Duration.zero);

      await service.resume();

      // Same barcode is accepted again after resume.
      platform._barcodesController.add(ean);
      await Future<void>.delayed(Duration.zero);

      expect(seen, [ean, ean]);
      expect(platform.startCalls, greaterThanOrEqualTo(1));

      await sub.cancel();
      await service.dispose();
    });

    test('start after pause restarts the platform', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      await service.pause();
      expect(platform.pauseCalls, 1);

      await service.start();
      expect(platform.startCalls, 1);

      await service.dispose();
    });

    test('forwards platform errors to the scans stream', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      final errors = <Object>[];
      final sub = service.scans.listen(
        (_) {},
        onError: (Object e, StackTrace s) => errors.add(e),
      );

      platform._barcodesController.addError('camera error');
      await Future<void>.delayed(Duration.zero);

      expect(errors, ['camera error']);

      await sub.cancel();
      await service.dispose();
    });

    test('dispose releases platform resources', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      await service.dispose();

      expect(platform.disposeCalls, 1);
    });
  });

  group('camera permission', () {
    test('exposes the initial permission status without throwing', () {
      final platform = _FakeScannerPlatform(
        permissionStatus: ScannerPermissionStatus.denied,
      );
      final service = BarcodeScannerService(platform);

      expect(service.permissionStatus, ScannerPermissionStatus.denied);
    });

    test('start never throws when permission is denied', () async {
      final platform = _FakeScannerPlatform(
        permissionStatus: ScannerPermissionStatus.denied,
      );
      final service = BarcodeScannerService(platform);

      await service.start();

      expect(platform.startCalls, 1);
      expect(service.permissionStatus, ScannerPermissionStatus.denied);
    });

    test('permissionStatusStream emits transitions', () async {
      final platform = _FakeScannerPlatform();
      final service = BarcodeScannerService(platform);

      final statuses = <ScannerPermissionStatus>[];
      final sub = service.permissionStatusStream.listen(statuses.add);

      platform.emitPermission(ScannerPermissionStatus.authorized);
      platform.emitPermission(ScannerPermissionStatus.denied);
      await Future<void>.delayed(Duration.zero);

      expect(
        statuses,
        [ScannerPermissionStatus.authorized, ScannerPermissionStatus.denied],
      );

      await sub.cancel();
      await service.dispose();
    });
  });
}