import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/domain/entities/additive.dart';
import 'package:scout_analysis/domain/entities/auth_user.dart';
import 'package:scout_analysis/domain/entities/scan_record.dart';
import 'package:scout_analysis/models/health_score.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/services/firebase/firestore/converters/additive_converter.dart';
import 'package:scout_analysis/services/firebase/firestore/converters/auth_user_converter.dart';
import 'package:scout_analysis/services/firebase/firestore/converters/product_converter.dart';
import 'package:scout_analysis/services/firebase/firestore/converters/scan_record_converter.dart';
import 'package:scout_analysis/services/firebase/firestore/firestore_paths.dart';
import 'package:scout_analysis/shared/enums/additive_risk.dart';
import 'package:scout_analysis/shared/enums/auth_provider.dart';
import 'package:scout_analysis/shared/enums/search_status.dart';

void main() {
  group('AdditiveConverter', () {
    const converter = AdditiveConverter();

    test('round-trips a full additive', () {
      const additive = Additive(
        code: 'E330',
        name: 'Citric acid',
        risk: AdditiveRisk.safe,
        descriptionEn: 'Naturally found in citrus fruit.',
        descriptionHi: 'खट्टे फलों में पाया जाता है',
        isAllergen: true,
      );
      final map = converter.toMap(additive);
      final restored = converter.fromMap(map);
      expect(restored.code, additive.code);
      expect(restored.name, additive.name);
      expect(restored.risk, additive.risk);
      expect(restored.descriptionEn, additive.descriptionEn);
      expect(restored.descriptionHi, additive.descriptionHi);
      expect(restored.isAllergen, additive.isAllergen);
    });

    test('falls back to unknown risk for missing/unknown values', () {
      final restored = converter.fromMap({
        'code': 'E999',
        'name': 'Mystery additive',
      });
      expect(restored.risk, AdditiveRisk.unknown);
      expect(restored.isAllergen, isFalse);
    });
  });

  group('AuthUserConverter', () {
    const converter = AuthUserConverter();

    test('round-trips a full profile and keeps uid as documentId', () {
      final createdAt = DateTime.utc(2026, 8, 4, 17, 0, 0);
      const user = AuthUser(
        uid: 'uid-123',
        provider: AuthProvider.google,
        email: 'user@example.com',
        displayName: 'Priya Sharma',
        photoUrl: 'https://example.com/photo.jpg',
        isEmailVerified: true,
      );
      final withDate = AuthUser(
        uid: user.uid,
        provider: user.provider,
        email: user.email,
        displayName: user.displayName,
        photoUrl: user.photoUrl,
        isEmailVerified: user.isEmailVerified,
        createdAt: createdAt,
      );

      final map = converter.toMap(withDate);
      final restored = converter.fromMap(map, documentId: 'uid-123');

      expect(restored.uid, 'uid-123');
      expect(restored.provider, AuthProvider.google);
      expect(restored.email, 'user@example.com');
      expect(restored.displayName, 'Priya Sharma');
      expect(restored.isEmailVerified, isTrue);
      expect(restored.createdAt, createdAt);
    });

    test('requires documentId', () {
      expect(
        () => converter.fromMap(const {'provider': 'anonymous'}),
        throwsFormatException,
      );
    });
  });

  group('ProductConverter', () {
    const converter = ProductConverter();

    test('round-trips a full product through map form', () {
      final product = Product(
        barcode: '8901058000818',
        name: 'Maggi 2 Minute Noodles Masala',
        brand: 'Nestlé Maggi',
        imageUrl: 'https://example.com/maggi.jpg',
        nutrition: const Nutrition(
          calories: 375,
          protein: 8.5,
          carbohydrates: 60,
          fat: 14,
          sodium: 800,
        ),
        ingredients: const [
          Ingredient(id: 'wheat_flour', name: 'Wheat flour'),
          Ingredient(id: 'palm_oil', name: 'Palm oil'),
          Ingredient(id: 'salt', name: 'Salt'),
        ],
        categories: const ['Instant Noodles', 'Snacks'],
        country: 'IN',
        createdAt: DateTime.utc(2026, 8, 6),
        updatedAt: DateTime.utc(2026, 8, 6),
      );

      final map = converter.toMap(product);
      final restored = converter.fromMap(map);

      expect(restored, product);
      expect(map['barcode'], '8901058000818');
      expect(map['nutrition'], isA<Map<String, dynamic>>());
      expect(map['createdAt'], '2026-08-06T00:00:00.000Z');
    });

    test('fromMap tolerates missing optional fields', () {
      final restored = converter.fromMap({
        'barcode': '123',
        'name': 'Test',
        'brand': 'Brand',
      });
      expect(restored.barcode, '123');
      expect(restored.name, 'Test');
      expect(restored.brand, 'Brand');
      expect(restored.imageUrl, isNull);
      expect(restored.nutrition, isNull);
      expect(restored.ingredients, isNull);
      expect(restored.categories, isNull);
      expect(restored.country, isNull);
      expect(restored.createdAt, isNull);
      expect(restored.updatedAt, isNull);
    });
  });

  group('ScanRecordConverter', () {
    const converter = ScanRecordConverter();

    test('round-trips a scan with all UI fields', () {
      final scannedAt = DateTime.utc(2026, 8, 4, 17, 30, 0);
      final record = ScanRecord(
        barcode: '8901058000818',
        scannedAt: scannedAt,
        method: ScanMethod.camera,
        product: const Product(
          barcode: '8901058000818',
          name: 'Maggi 2 Minute Noodles Masala',
          brand: 'Nestlé Maggi',
        ),
        userId: 'uid-123',
        productName: 'Maggi 2 Minute Noodles Masala',
        image: 'https://example.com/maggi.png',
        healthScore: const HealthScore(
          overallScore: 72,
          positives: ['High fibre'],
          warnings: ['High sodium'],
          recommendations: ['Consume in moderation'],
        ),
        searchStatus: SearchStatus.found,
      );

      final map = converter.toMap(record);
      final restored = converter.fromMap(map);

      expect(restored.barcode, '8901058000818');
      expect(restored.scannedAt, scannedAt);
      expect(restored.method, ScanMethod.camera);
      expect(restored.product, isNotNull);
      expect(restored.product!.name, 'Maggi 2 Minute Noodles Masala');
      expect(restored.userId, 'uid-123');
      expect(restored.productName, 'Maggi 2 Minute Noodles Masala');
      expect(restored.image, 'https://example.com/maggi.png');
      expect(restored.healthScore, isNotNull);
      expect(restored.healthScore!.overallScore, 72);
      expect(restored.searchStatus, SearchStatus.found);
    });

    test('round-trips a scan without a resolved product', () {
      final record = ScanRecord(
        barcode: '0000000000000',
        scannedAt: DateTime.utc(2026, 1, 1),
        method: ScanMethod.manualEntry,
      );

      final map = converter.toMap(record);
      final restored = converter.fromMap(map);

      expect(restored.product, isNull);
      expect(restored.method, ScanMethod.manualEntry);
      expect(map['product'], isNull);
    });

    test('falls back to camera for unknown method', () {
      final restored = converter.fromMap({
        'barcode': '123',
        'scannedAt': '2026-08-04T17:30:00.000Z',
        'method': 'laser',
      });
      expect(restored.method, ScanMethod.camera);
    });
  });

  group('FirestorePaths', () {
    test('builds collection and document paths', () {
      expect(FirestorePaths.users, 'users');
      expect(FirestorePaths.products, 'products');
      expect(FirestorePaths.scans, 'scans');
      expect(FirestorePaths.userScans('u1'), 'users/u1/scans');
      expect(FirestorePaths.userDocument('u1'), 'users/u1');
      expect(FirestorePaths.productDocument('8901058000818'), 'products/8901058000818');
    });
  });
}