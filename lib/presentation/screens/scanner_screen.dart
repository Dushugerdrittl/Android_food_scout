import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/utils/result.dart';
import '../../services/barcode_scanning/barcode_scan.dart';
import '../../services/barcode_scanning/barcode_scanner_providers.dart';
import '../../services/barcode_scanning/barcode_scanner_service.dart';
import '../../services/barcode_scanning/scanner_platform.dart';
import '../../services/product_lookup/product_lookup_providers.dart';
import '../../models/health_score.dart';
import '../../theme/app_spacing.dart';
import '../providers/history_providers.dart';
import '../utils/health_score_calculator.dart';

/// Scanner tab: live camera preview with a scan-frame overlay and a toolbar
/// (torch, camera switch, manual entry).
///
/// Scanning policy is enforced by [BarcodeScannerService]: pause-on-success
/// freezes the camera after a read so the screen can navigate to product
/// detail; the user returns here to resume (dedupe memory is cleared).
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  StreamSubscription<BarcodeScan>? _scansSub;
  StreamSubscription<ScannerPermissionStatus>? _permissionSub;
  bool _torchOn = false;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScanning());
  }

  Future<void> _startScanning() async {
    final service = ref.read(barcodeScannerServiceProvider);

    _scansSub ??= service.scans.listen(_onBarcode);
    // Recover gracefully: when the user grants permission in settings and
    // returns, restart the camera automatically.
    _permissionSub ??= service.permissionStatusStream.listen((status) {
      if (status == ScannerPermissionStatus.authorized) {
        ref.read(barcodeScannerServiceProvider).start();
      }
    });

    await service.start();
    if (mounted) setState(() {});
  }

  Future<void> _onBarcode(BarcodeScan scan) async {
    if (_processing) return;
    _processing = true;

    // Look up the product so the scan can be recorded with its full profile,
    // then navigate to the detail screen. A lookup failure is not fatal — the
    // bare barcode is still recorded so the scan is never lost.
    final lookup = ref.read(productLookupServiceProvider);
    String? name;
    String? image;
    HealthScore? score;
    final result = await lookup.lookupBarcode(scan.value);
    switch (result) {
      case Success(:final value):
        name = value.name;
        image = value.imageUrl;
        score = healthScoreCalculator.calculate(
          nutrition: value.nutrition,
          ingredients: value.ingredients,
        );
      case Failure():
        break;
    }

    await ref
        .read(scanHistoryControllerProvider.notifier)
        .record(barcode: scan.value, productName: name, image: image, healthScore: score);

    if (!mounted) return;
    context.push(AppRoutes.productOf(scan.value));
    _processing = false;
  }

  @override
  void dispose() {
    _scansSub?.cancel();
    _permissionSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(barcodeScannerServiceProvider);
    final permission = service.permissionStatus;

    if (permission == ScannerPermissionStatus.denied) {
      return _PermissionDeniedView(onRetry: _startScanning);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live camera feed.
          service.preview,
          // Dimmed corners + scan frame.
          CustomPaint(painter: _ScanFramePainter()),
          // Top status hint.
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.all(AppSpacing.md),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: Colors.white70,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Point the frame at a product barcode',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Bottom toolbar: torch, camera switch, manual entry.
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ToolbarButton(
                      icon: _torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      label: _torchOn ? 'Torch' : 'Flash',
                      onTap: () async {
                        await service.toggleTorch();
                        if (mounted) setState(() => _torchOn = !_torchOn);
                      },
                    ),
                    _ToolbarButton(
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera',
                      onTap: service.switchCamera,
                    ),
                    _ToolbarButton(
                      icon: Icons.edit_note_rounded,
                      label: 'Manual',
                      onTap: () => context.push(AppRoutes.manualEntry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionDeniedView extends StatelessWidget {
  const _PermissionDeniedView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.no_photography_rounded,
                  size: 56,
                  color: scheme.error,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Camera access needed',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Food Scout needs the camera to scan barcodes. '
                  'Enable camera access in your device settings, then come back.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: () => AppSettings.openAppSettings(),
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('Open settings'),
                ),
                TextButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the four dimmed edges and the highlighted scan frame.
class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.72,
      height: size.height * 0.32,
    );

    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(
        RRect.fromRectAndRadius(frame, const Radius.circular(16)),
      );
    canvas.drawPath(mask, Paint()..color = Colors.black45);

    // Corner brackets.
    final cornerPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const corner = 24.0;
    final path = Path()
      ..moveTo(frame.left, frame.top + corner)
      ..lineTo(frame.left, frame.top)
      ..lineTo(frame.left + corner, frame.top)
      ..moveTo(frame.right - corner, frame.top)
      ..lineTo(frame.right, frame.top)
      ..lineTo(frame.right, frame.top + corner)
      ..moveTo(frame.right, frame.bottom - corner)
      ..lineTo(frame.right, frame.bottom)
      ..lineTo(frame.right - corner, frame.bottom)
      ..moveTo(frame.left + corner, frame.bottom)
      ..lineTo(frame.left, frame.bottom)
      ..lineTo(frame.left, frame.bottom - corner);
    canvas.drawPath(path, cornerPaint);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) => false;
}
