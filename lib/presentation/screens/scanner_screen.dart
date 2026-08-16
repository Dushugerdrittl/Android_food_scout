import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/search_status_ext.dart';
import '../../models/health_score.dart';
import '../../models/scan_history.dart';
import '../../services/barcode_scanning/barcode_scan.dart';
import '../../services/barcode_scanning/barcode_scanner_providers.dart';
import '../../services/barcode_scanning/barcode_scanner_service.dart';
import '../../services/barcode_scanning/scanner_platform.dart';
import '../../shared/enums/search_status.dart';
import '../../theme/app_spacing.dart';
import '../providers/auth_providers.dart';
import '../providers/history_providers.dart';
import '../providers/product_lookup_providers.dart';
import '../providers/recent_scans_provider.dart';
import '../providers/scan_history_sync_service_provider.dart';
import '../providers/synced_history_providers.dart';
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

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with WidgetsBindingObserver {
  StreamSubscription<BarcodeScan>? _scansSub;
  StreamSubscription<ScannerPermissionStatus>? _permissionSub;
  bool _torchOn = false;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScanning());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted || _processing) {
      return;
    }

    unawaited(_resumeIfNeeded());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resumeIfNeeded());
    }
  }

  Future<void> _resumeIfNeeded() async {
    final service = ref.read(barcodeScannerServiceProvider);
    if (!mounted || _processing) {
      return;
    }

    if (service.isPaused) {
      await service.resume();
    } else if (service.permissionStatus == ScannerPermissionStatus.authorized) {
      await service.start();
    }

    if (mounted) setState(() {});
  }

  Future<void> _startScanning() async {
    final service = ref.read(barcodeScannerServiceProvider);

    _scansSub ??= service.scans.listen(_onBarcode);
    // Recover gracefully: when the user grants permission in settings and
    // returns, restart the camera automatically.
    _permissionSub ??= service.permissionStatusStream.listen((status) {
      if (status == ScannerPermissionStatus.authorized) {
        unawaited(_resumeIfNeeded());
        if (mounted) setState(() {});
      }
    });

    await service.start();
    if (mounted) setState(() {});
  }

  Future<void> _onBarcode(BarcodeScan scan) async {
    if (_processing) return;
    _processing = true;

    try {
      // The scan subscription is cancelled on dispose, so this is only a
      // defensive guard (an unmount mid-lookup is fine — see the finally).
      if (!mounted) return;

      // Capture dependencies up-front (while mounted): the detail screen's
      // lookup future is awaited below, so history is recorded with the same
      // result the user sees — one provider-chain traversal per scan, not two.
      final lookupFuture = ref.read(productDetailProvider(scan.value).future);

      // Record scan for Part 2 comparison feature.
      ref.read(recentScansProvider.notifier).recordScan(scan.value);

      // Navigate optimistically — the detail screen owns the offline-first
      // lookup (device cache → Firestore → provider chain) and renders its
      // own loading state, so a slow or missing source never blocks the
      // scanner.
      context.push(AppRoutes.productOf(scan.value));

      // Record the scan in the background with its full profile. A lookup
      // failure is not fatal — the bare barcode is still recorded so the scan
      // is never lost.
      String? name;
      SearchStatus searchStatus = SearchStatus.error;
      int scoreValue = 50;

      try {
        final product = await lookupFuture;
        name = product.name;
        searchStatus = SearchStatus.found;
        final score = healthScoreCalculator.calculate(
          nutrition: product.nutrition,
          ingredients: product.ingredients,
        );
        scoreValue = score.overallScore?.toInt() ?? 50;
      } on AppFailure catch (e) {
        searchStatus = SearchStatusX.fromFailure(e);
      }

      // Record scan locally and sync to the cloud if authenticated.
      final scanToRecord = ScanHistory(
        userId: ref.read(currentUserProvider)?.uid ?? '', // Will be empty for guests
        barcode: scan.value,
        productName: name,
        searchStatus: searchStatus,
        scanTime: DateTime.now().toUtc(),
        healthScore: name != null ? HealthScore(overallScore: scoreValue) : null,
      );

      // 1. Record to local Hive cache (for all users)
      await ref.read(scanHistoryControllerProvider.notifier).record(scanToRecord);

      // 2. Record to Firestore (for all users with a UID)
      await ref.read(scanHistorySyncServiceProvider).recordScan(scanToRecord).then((_) {
        // Invalidate both cloud providers to force a refresh on history/home screens.
        ref.invalidate(authAwareUserChoiceProvider);
        ref.invalidate(authAwareScanHistoryProvider);
      });
    } catch (_) {
      // Best-effort: neither an unexpected lookup error nor a failing history
      // write should crash the scan loop — the product is already visible on
      // the detail screen (or its error state).
    } finally {
      // Always release the guard — also when this widget is unmounted
      // mid-lookup or recording throws — so the scanner is never wedged.
      _processing = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live camera feed.
          service.preview,
          // Dimmed corners + scan frame.
          CustomPaint(
            painter: _ScanFramePainter(
              overlayColor: scheme.surface.withValues(alpha: 0.45),
              frameColor: scheme.onSurface,
            ),
          ),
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
                  color: scheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: scheme.onSurface,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Point the frame at a product barcode',
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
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
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surface.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: scheme.onSurface, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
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
                TextButton(onPressed: onRetry, child: const Text('Try again')),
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
  const _ScanFramePainter({
    required this.overlayColor,
    required this.frameColor,
  });

  final Color overlayColor;
  final Color frameColor;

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
      ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(16)));
    canvas.drawPath(mask, Paint()..color = overlayColor);

    // Corner brackets.
    final cornerPaint = Paint()
      ..color = frameColor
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
