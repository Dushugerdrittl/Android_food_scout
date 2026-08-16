import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/domain/entities/scan_record.dart';
import 'package:scout_analysis/models/health_score.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/services/firebase/firestore/scan_history_sync_service.dart';
import 'package:scout_analysis/shared/enums/search_status.dart';

void main() {
  group('ScanHistorySyncService converters', () {
    test('ScanHistory.toScanRecord maps all fields', () {
      final scan = ScanHistory(
        userId: 'uid-1',
        barcode: '8901058000818',
        scanTime: DateTime.utc(2026, 8, 4, 17, 30, 0),
        productName: 'Maggi',
        image: 'https://example.com/maggi.png',
        healthScore: const HealthScore(overallScore: 72),
        searchStatus: SearchStatus.found,
      );

      final record = scan.toScanRecord();

      expect(record.barcode, '8901058000818');
      expect(record.scannedAt, scan.scanTime);
      expect(record.userId, 'uid-1');
      expect(record.productName, 'Maggi');
      expect(record.image, 'https://example.com/maggi.png');
      expect(record.healthScore, isNotNull);
      expect(record.healthScore!.overallScore, 72);
      expect(record.searchStatus, SearchStatus.found);
    });

    test('ScanHistorySyncService.toRecord creates ScanRecord', () {
      final scan = ScanHistory(
        userId: 'uid-1',
        barcode: '8901058000818',
        scanTime: DateTime.utc(2026, 8, 4, 17, 30, 0),
        productName: 'Maggi',
        searchStatus: SearchStatus.notFound,
      );

      final record = ScanHistorySyncService.toRecord(scan);

      expect(record.barcode, '8901058000818');
      expect(record.scannedAt, scan.scanTime);
      expect(record.method, ScanMethod.camera);
      expect(record.userId, 'uid-1');
      expect(record.productName, 'Maggi');
      expect(record.searchStatus, SearchStatus.notFound);
    });

    test('ScanHistorySyncService.toHistory recreates ScanHistory', () {
      final record = ScanRecord(
        barcode: '8901058000818',
        scannedAt: DateTime.utc(2026, 8, 4, 17, 30, 0),
        method: ScanMethod.camera,
        userId: 'uid-1',
        productName: 'Maggi',
        searchStatus: SearchStatus.found,
      );

      final history = ScanHistorySyncService.toHistory(record, 'uid-1');

      expect(history.userId, 'uid-1');
      expect(history.barcode, '8901058000818');
      expect(history.scanTime, record.scannedAt);
      expect(history.productName, 'Maggi');
      expect(history.searchStatus, SearchStatus.found);
    });
  });
}
