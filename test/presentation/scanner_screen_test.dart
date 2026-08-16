import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:scout_analysis/core/errors/failure.dart';
import 'package:scout_analysis/models/ingredient.dart';
import 'package:scout_analysis/models/nutrition.dart';
import 'package:scout_analysis/models/product.dart';
import 'package:scout_analysis/models/scan_history.dart';
import 'package:scout_analysis/presentation/providers/history_providers.dart';
import 'package:scout_analysis/presentation/providers/product_lookup_providers.dart';
import 'package:scout_analysis/presentation/screens/product_detail_screen.dart';
import 'package:scout_analysis/presentation/screens/scanner_screen.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scan.dart';
import 'package:scout_analysis/services/barcode_scanning/barcode_scanner_providers.dart';
import 'package:scout_analysis/services/barcode_scanning/scanner_platform.dart';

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

/// Camera platform fake: never touches a real camera, and lets tests emit
/// barcode frames on demand.
class _FakeScannerPlatform implements ScannerPlatform {
  final _barcodesController = StreamController<BarcodeScan>.broadcast();
  final _permissionStatusController =
      StreamController<ScannerPermissionStatus>.broadcast();

  _FakeScannerPlatform();

  @override
  ScannerPermissionStatus permissionStatus = ScannerPermissionStatus.authorized;

  int startCalls = 0;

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
  Future<void> pause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> switchCamera() async {}

  @override
  Future<void> dispose() async {
    // Both the platform provider and the service dispose the platform — keep
    // this idempotent so the test teardown never double-closes a controller.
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

/// History controller fake: captures the records made by the scanner without
/// touching Hive, and can be told to fail a write.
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

/// Minimal router: the scanner tab plus the product-detail route it pushes.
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

/// Emits [scan] and pumps through the GoRouter push so the detail route is
/// fully built. A pending lookup keeps the detail screen's spinner animating,
/// which rules out [WidgetTester.pumpAndSettle], so advance explicit frames.
Future<void> _emitAndPush(
  WidgetTester tester,
  _FakeScannerPlatform platform,
  BarcodeScan scan,
) async {
  platform.emitBarcode(scan);
  await tester.pump(); // Deliver the scan → _onBarcode runs.
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 400));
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
        ],
        child: MaterialApp.router(routerConfig: _buildRouter()),
      ),
    );
    await tester.pump(); // Post-frame: subscribe to scans and start the camera.

    await _emitAndPush(tester, platform, _ean);

    // The detail route is pushed while the lookup is still pending.
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(history.recorded, isEmpty);

    lookups[_ean.value]!.complete(_product);
    await tester.pumpAndSettle();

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
        ],
        child: MaterialApp.router(routerConfig: _buildRouter()),
      ),
    );
    await tester.pump();

    platform.emitBarcode(_ean);
    await tester.pumpAndSettle();

    expect(find.text('Product not found'), findsOneWidget);
    expect(history.recorded, hasLength(1));
    expect(history.recorded.single.barcode, _ean.value);
    expect(history.recorded.single.productName, isNull);
    expect(history.recorded.single.healthScore, isNull);

    // A second scan (different barcode) is still processed — the guard was
    // released even though the first lookup failed.
    platform.emitBarcode(_otherEan);
    await tester.pumpAndSettle();

    expect(history.recorded, hasLength(2));
    expect(history.recorded.last.barcode, _otherEan.value);
  });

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
        ],
        child: MaterialApp.router(routerConfig: _buildRouter()),
      ),
    );
    await tester.pump();

    platform.emitBarcode(_ean);
    await tester.pumpAndSettle();

    // The failed write was swallowed (no unhandled exception) and the product
    // is still shown on the detail screen.
    expect(tester.takeException(), isNull);
    expect(history.recorded, isEmpty);
    expect(find.text('Sample Masala Noodles'), findsOneWidget);

    // The guard was released — the next scan is recorded normally.
    history.recordError = null;
    platform.emitBarcode(_otherEan);
    await tester.pumpAndSettle();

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
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await _emitAndPush(tester, platform, _ean);

    // The lookup is still pending; unmount the scanner (and detail) mid-lookup.
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    router.go('/host');
    await tester.pumpAndSettle();
    expect(find.byType(ScannerScreen), findsNothing);

    // Completing the lookup afterwards must not crash — the scan is recorded
    // with the profile, and the guard on the (disposed) state was released.
    lookups[_ean.value]!.complete(_product);
    await tester.pumpAndSettle();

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
      // No live preview/toolbar while the camera is unavailable.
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

      // The user grants access in device settings and returns to the app.
      platform.permissionStatus = ScannerPermissionStatus.authorized;
      platform.emitPermission(ScannerPermissionStatus.authorized);
      await tester.pumpAndSettle();

      expect(find.text('Point the frame at a product barcode'), findsOneWidget);
      expect(platform.startCalls, greaterThan(startsBefore));
    });
  });
}
