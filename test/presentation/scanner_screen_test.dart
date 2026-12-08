import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/presentation/providers/favorites_provider.dart';
import 'package:scout_analysis/presentation/providers/history_providers.dart';
import 'package:scout_analysis/presentation/providers/product_lookup_providers.dart';
import 'package:scout_analysis/presentation/providers/scan_history_sync_service_provider.dart';
import 'package:scout_analysis/presentation/screens/product_detail_screen.dart';
import 'package:scout_analysis/presentation/screens/scanner_screen.dart';
import 'package:scout_analysis/presentation/widgets/skeleton_loading.dart';
import 'package:scout_analysis/services/auth/auth_service.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scan.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scanner_providers.dart';
import 'package:scout_analysis/services/barcode_scanning/scanner_platform.dart';
import 'package:scout_analysis/services/firebase/firestore/scan_history_sync_service.dart';

const _ean = BarcodeScan(
  value: '8901058202540',
  format: BarcodeScanFormat.ean13,
);
const _otherEan = BarcodeScan(
  value: '5901234123457',
  format: BarcodeScanFormat.ean13,
);

final _product = Product(
  barcode: _ean.value,
  name: 'Sample Masala Noodles',
  brand: 'Sample Brands',
  imageUrl: null,
  nutrition: const Nutrition(
    calories: 380,
    protein: 8,
    fat: 14,
    saturatedFat: 6,
    carbohydrates: 55,
    sugar: 5,
    fiber: 2,
    sodium: 1320,
    servingSize: '100 g',
  ),
  ingredients: [
    Ingredient(id: 'wheat_flour', name: 'Wheat flour'),
    Ingredient(id: 'palm_oil', name: 'Palm oil'),
    Ingredient(id: 'salt', name: 'Salt'),
    Ingredient(id: 'spices', name: 'Spices'),
  ],
  country: 'IN',
);

class _FakeScannerPlatform implements ScannerPlatform {
  final _barcodesController = StreamController<BarcodeScan>.broadcast();
  final _permissionStatusController =
      StreamController<ScannerPermissionStatus>.broadcast();

  _FakeScannerPlatform();

  @override
  ScannerPermissionStatus permissionStatus = ScannerPermissionStatus.authorized;

  int startCalls = 0;
  int pauseCalls = 0;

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
  Future<void> stop() async {}

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> switchCamera() async {}

  @override
  Future<void> dispose() async {
    if (!_permissionStatusController.isClosed) {
      await _permissionStatusController.close();
    }
    if (!_barcodesController.isClosed) {
      await _barcodesController.close();
    }
  }

  void emitBarcode(BarcodeScan scan) => _barcodesController.add(scan);

  void emitPermission(ScannerPermissionStatus status) =>
      _permissionStatusController.add(status);
}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

class _MockAuthService extends Mock implements AuthService {}

class _FakeScanHistorySyncService extends ScanHistorySyncService {
  _FakeScanHistorySyncService()
    : super(
        firestore: _MockFirebaseFirestore(),
        authService: _MockAuthService(),
      );

  @override
  Future<Result<void>> recordScan(ScanHistory scan) async {
    return Success(null);
  }
}

class _RecordingHistoryController extends ScanHistoryController {
  final recorded = <ScanHistory>[];
  Object? recordError;

  @override
  Future<List<ScanHistory>> build() async => const [];

  @override
  Future<void> record(ScanHistory scan) async {
    if (recordError != null) throw recordError!;
    recorded.add(scan);
  }
}

GoRouter _buildRouter() => GoRouter(
  initialLocation: '/scan',
  routes: [
    GoRoute(path: '/scan', builder: (_, _) => const ScannerScreen()),
    GoRoute(
      path: '/host',
      builder: (_, _) => const Scaffold(body: Center(child: Text('host'))),
    ),
    GoRoute(
      path: '/product/:barcode',
      builder: (context, state) =>
          ProductDetailScreen(barcode: state.pathParameters['barcode']!),
    ),
  ],
);

Future<void> _emitAndPush(
  WidgetTester tester,
  _FakeScannerPlatform platform,
  BarcodeScan scan,
) async {
  platform.emitBarcode(scan);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Bounded pump used instead of `pumpAndSettle` for scanner tests.
///
/// The scanner screen runs a continuously repeating laser-sweep animation, so
/// `pumpAndSettle` would never settle. Pushing a fixed window of fake time
/// lets async navigations / lookups complete while the animation is running.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('navigates to product detail before the lookup completes and '
      'records the full profile afterwards', (tester) async {
    final platform = _FakeScannerPlatform();
    final history = _RecordingHistoryController();
    final lookups = <String, Completer<Product>>{};

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannerPlatformProvider.overrideWithValue(platform),
          productDetailProvider.overrideWith(
            (ref, barcode) =>
                (lookups[barcode] ??= Completer<Product>()).future,
          ),
          scanHistoryControllerProvider.overrideWith(() => history),
          scanHistorySyncServiceProvider.overrideWith(
            (ref) => _FakeScanHistorySyncService(),
          ),
          isFavoriteProvider.overrideWith((ref, barcode) => false),
        ],
        child: MaterialApp.router(routerConfig: _buildRouter()),
      ),
    );
    await tester.pump();

    await _emitAndPush(tester, platform, _ean);

    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.byType(ProductDetailSkeleton), findsOneWidget);
    expect(history.recorded, isEmpty);

    lookups[_ean.value]!.complete(_product);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Sample Masala Noodles'), findsOneWidget);
    expect(history.recorded, hasLength(1));
    expect(history.recorded.single.barcode, _ean.value);
    expect(history.recorded.single.productName, 'Sample Masala Noodles');
    expect(history.recorded.single.image, isNull);
    expect(history.recorded.single.healthScore, isNotNull);
  });

  testWidgets('records a bare scan when the lookup fails and keeps accepting '
      'scans (guard resets)', (tester) async {
    final platform = _FakeScannerPlatform();
    final history = _RecordingHistoryController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannerPlatformProvider.overrideWithValue(platform),
          productDetailProvider.overrideWith(
            (ref, barcode) async => throw const NotFoundFailure('unknown'),
          ),
          scanHistoryControllerProvider.overrideWith(() => history),
          scanHistorySyncServiceProvider.overrideWith(
            (ref) => _FakeScanHistorySyncService(),
          ),
          isFavoriteProvider.overrideWith((ref, barcode) => false),
        ],
        child: MaterialApp.router(routerConfig: _buildRouter()),
      ),
    );
    await tester.pump();

    platform.emitBarcode(_ean);
    await _settle(tester);

    expect(find.text('Product not found'), findsOneWidget);
    expect(history.recorded, hasLength(1));
    expect(history.recorded.single.barcode, _ean.value);
    expect(history.recorded.single.productName, isNull);
    expect(history.recorded.single.healthScore, isNull);

    platform.emitBarcode(_otherEan);
    await _settle(tester);

    expect(history.recorded, hasLength(2));
    expect(history.recorded.last.barcode, _otherEan.value);
  });

  testWidgets(
    'resumes the camera after returning while scan processing is pending',
    (tester) async {
      final platform = _FakeScannerPlatform();
      final history = _RecordingHistoryController();
      final lookups = <String, Completer<Product>>{};
      final router = _buildRouter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scannerPlatformProvider.overrideWithValue(platform),
            productDetailProvider.overrideWith(
              (ref, barcode) =>
                  (lookups[barcode] ??= Completer<Product>()).future,
            ),
            scanHistoryControllerProvider.overrideWith(() => history),
            scanHistorySyncServiceProvider.overrideWith(
              (ref) => _FakeScanHistorySyncService(),
            ),
            isFavoriteProvider.overrideWith((ref, barcode) => false),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();

      final startsBeforeScan = platform.startCalls;
      await _emitAndPush(tester, platform, _ean);
      expect(platform.pauseCalls, 1);
      expect(find.byType(ProductDetailScreen), findsOneWidget);

      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ScannerScreen), findsOneWidget);
      expect(platform.startCalls, startsBeforeScan);

      lookups[_ean.value]!.complete(_product);
      await _settle(tester);

      expect(history.recorded, hasLength(1));
      expect(platform.startCalls, greaterThan(startsBeforeScan));
    },
  );

  testWidgets('a failing history write does not crash the scan loop or wedge '
      'the scanner', (tester) async {
    final platform = _FakeScannerPlatform();
    final history = _RecordingHistoryController()
      ..recordError = StateError('disk full');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannerPlatformProvider.overrideWithValue(platform),
          productDetailProvider.overrideWith((ref, barcode) async => _product),
          scanHistoryControllerProvider.overrideWith(() => history),
          scanHistorySyncServiceProvider.overrideWith(
            (ref) => _FakeScanHistorySyncService(),
          ),
          isFavoriteProvider.overrideWith((ref, barcode) => false),
        ],
        child: MaterialApp.router(routerConfig: _buildRouter()),
      ),
    );
    await tester.pump();

    platform.emitBarcode(_ean);
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(history.recorded, isEmpty);
    expect(find.text('Sample Masala Noodles'), findsOneWidget);

    history.recordError = null;
    platform.emitBarcode(_otherEan);
    await _settle(tester);

    expect(history.recorded, hasLength(1));
    expect(history.recorded.single.barcode, _otherEan.value);
    expect(history.recorded.single.productName, 'Sample Masala Noodles');
  });

  testWidgets('unmounting mid-lookup does not lose the scan or throw', (
    tester,
  ) async {
    final platform = _FakeScannerPlatform();
    final history = _RecordingHistoryController();
    final lookups = <String, Completer<Product>>{};

    final router = _buildRouter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannerPlatformProvider.overrideWithValue(platform),
          productDetailProvider.overrideWith(
            (ref, barcode) =>
                (lookups[barcode] ??= Completer<Product>()).future,
          ),
          scanHistoryControllerProvider.overrideWith(() => history),
          scanHistorySyncServiceProvider.overrideWith(
            (ref) => _FakeScanHistorySyncService(),
          ),
          isFavoriteProvider.overrideWith((ref, barcode) => false),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await _emitAndPush(tester, platform, _ean);

    expect(find.byType(ProductDetailScreen), findsOneWidget);
    router.go('/host');
    await _settle(tester);
    expect(find.byType(ScannerScreen), findsNothing);

    lookups[_ean.value]!.complete(_product);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(history.recorded, hasLength(1));
    expect(history.recorded.single.barcode, _ean.value);
    expect(history.recorded.single.productName, 'Sample Masala Noodles');
  });

  group('scanner permission states', () {
    testWidgets('shows the live scanning UI when the camera is authorized', (
      tester,
    ) async {
      final platform = _FakeScannerPlatform();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [scannerPlatformProvider.overrideWithValue(platform)],
          child: MaterialApp.router(routerConfig: _buildRouter()),
        ),
      );
      await tester.pump();

      expect(find.text('Point the frame at a product barcode'), findsOneWidget);
      expect(find.text('Flash'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Manual'), findsOneWidget);
    });

    testWidgets('shows the permission recovery view when camera access is '
        'denied', (tester) async {
      final platform = _FakeScannerPlatform()
        ..permissionStatus = ScannerPermissionStatus.denied;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [scannerPlatformProvider.overrideWithValue(platform)],
          child: MaterialApp.router(routerConfig: _buildRouter()),
        ),
      );
      await tester.pump();

      expect(find.text('Camera access needed'), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Point the frame at a product barcode'), findsNothing);
    });

    testWidgets('restarts the camera when permission is granted later', (
      tester,
    ) async {
      final platform = _FakeScannerPlatform()
        ..permissionStatus = ScannerPermissionStatus.denied;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [scannerPlatformProvider.overrideWithValue(platform)],
          child: MaterialApp.router(routerConfig: _buildRouter()),
        ),
      );
      await tester.pump();
      expect(find.text('Camera access needed'), findsOneWidget);
      final startsBefore = platform.startCalls;

      platform.permissionStatus = ScannerPermissionStatus.authorized;
      platform.emitPermission(ScannerPermissionStatus.authorized);
      await _settle(tester);

      expect(find.text('Point the frame at a product barcode'), findsOneWidget);
      expect(platform.startCalls, greaterThan(startsBefore));
    });
  });
}
