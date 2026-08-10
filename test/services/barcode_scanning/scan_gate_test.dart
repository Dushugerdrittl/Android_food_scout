import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scan.dart';
import 'package:scout_analysis/services/barcode_scanning/scan_gate.dart';

void main() {
  const ean = BarcodeScan(value: '8901058202540', format: BarcodeScanFormat.ean13);

  group('ScanGate', () {
    test('accepts a new barcode value', () {
      final gate = ScanGate();

      expect(gate.tryAccept(ean), isTrue);
      expect(gate.lastValue, '8901058202540');
    });

    test('rejects the same barcode within the grace period', () {
      final gate = ScanGate();
      gate.tryAccept(ean);

      expect(gate.tryAccept(ean), isFalse);
    });

    test('accepts a different barcode immediately', () {
      final gate = ScanGate();
      gate.tryAccept(ean);

      expect(
        gate.tryAccept(const BarcodeScan(value: '5901234123457')),
        isTrue,
      );
    });

    test('rejects empty values', () {
      final gate = ScanGate();

      expect(gate.tryAccept(const BarcodeScan(value: '  ')), isFalse);
    });

    test('trims whitespace before comparing', () {
      final gate = ScanGate();

      expect(gate.tryAccept(const BarcodeScan(value: '  8901058202540  ')), isTrue);
      expect(gate.tryAccept(ean), isFalse);
    });

    test('accepts the same barcode again after the grace period', () async {
      final gate = ScanGate(gracePeriod: const Duration(milliseconds: 10));
      gate.tryAccept(ean);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(gate.tryAccept(ean), isTrue);
    });

    test('reset clears dedupe memory so the same value is accepted again', () {
      final gate = ScanGate();
      gate.tryAccept(ean);

      gate.reset();

      expect(gate.tryAccept(ean), isTrue);
    });
  });
}