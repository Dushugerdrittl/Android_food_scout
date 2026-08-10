import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/services/firebase/storage/storage_paths.dart';

void main() {
  group('StoragePaths', () {
    test('builds product image paths', () {
      expect(
        StoragePaths.productImage('8901058000818'),
        'products/8901058000818/images/package.jpg',
      );
      expect(
        StoragePaths.productLabelImage('8901058000818'),
        'products/8901058000818/images/label.jpg',
      );
    });

    test('builds user avatar path', () {
      expect(StoragePaths.userAvatar('uid-123'), 'users/uid-123/avatar.jpg');
    });

    test('builds scan image path', () {
      expect(
        StoragePaths.scanImage('uid-123', 'scan-456'),
        'users/uid-123/scans/scan-456.jpg',
      );
    });

    test('top-level folders are declared but not created', () {
      expect(StoragePaths.products, 'products');
      expect(StoragePaths.users, 'users');
      expect(StoragePaths.scans, 'scans');
    });
  });
}