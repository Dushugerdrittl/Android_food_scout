import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../providers/history_providers.dart';
import '../providers/product_lookup_providers.dart';
import '../providers/recent_scans_provider.dart';
import '../providers/auth_providers.dart';
import '../providers/streak_provider.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/synced_history_providers.dart';
import '../providers/merged_scan_history_provider.dart';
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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  StreamSubscription<BarcodeScan>? _scansSub;
  StreamSubscription<ScannerPermissionStatus>? _permissionSub;
  bool _torchOn = false;
  bool _processing = false;
  bool _scanningStarted = false;
  bool _resumePending = false;
  bool _resumeInFlight = false;

  // --- Viewfinder sweeping laser animation ---
  late final AnimationController _laserController;
  late final Animation<double> _laserProgress;
  bool? _motionAllowed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    // Sweep top(0) -> bottom(1) and stop-and-restart smoothly (easeInOut).
    _laserProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _laserController, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScanning());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_resumeIfNeeded());
    } else {
      unawaited(_pauseIfNeeded());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!mounted) return;
    final motionAllowed = !MediaQuery.of(context).disableAnimations;
    if (_motionAllowed != motionAllowed) {
      _motionAllowed = motionAllowed;
      if (motionAllowed) {
        _laserController.repeat();
      } else {
        _laserController
          ..stop()
          ..value = 0;
      }
    }

    if (!_scanningStarted) return;
    if (_isScannerVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resumeIfNeeded());
    } else {
      unawaited(_pauseIfNeeded());
    }
  }

  bool get _isScannerVisible {
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != null && lifecycleState != AppLifecycleState.resumed) {
      return false;
    }
    if (!TickerMode.valuesOf(context).enabled) return false;
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  Future<void> _resumeIfNeeded() async {
    if (!mounted || !_isScannerVisible) return;
    if (_processing || _resumeInFlight) {
      _resumePending = true;
      return;
    }

    _resumeInFlight = true;
    try {
      final service = ref.read(barcodeScannerServiceProvider);
      if (service.isPaused) {
        await service.resume();
      } else if (service.permissionStatus ==
          ScannerPermissionStatus.authorized) {
        await service.start();
      }

      _resumePending = false;
      if (mounted) setState(() {});
    } finally {
      _resumeInFlight = false;
      if (_resumePending && !_processing && mounted && _isScannerVisible) {
        _resumePending = false;
        unawaited(_resumeIfNeeded());
      }
    }
  }

  Future<void> _pauseIfNeeded() async {
    if (!mounted || !_scanningStarted) return;
    final service = ref.read(barcodeScannerServiceProvider);
    if (!service.isPaused) await service.pause();
  }

  Future<void> _startScanning() async {
    if (_scanningStarted) return;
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
    _scanningStarted = true;
    if (mounted) setState(() {});
  }

  Future<void> _onBarcode(BarcodeScan scan) async {
    if (_processing) {
      _resumePending = true;
      return;
    }
    _processing = true;

    // Immediate, lightweight tactile feedback on a successful read.
    // Debouncing across camera frames is handled by [ScanGate] +
    // the [_processing] guard above, so this fires once per scan just
    // before the UI navigates away / pauses the camera.
    unawaited(HapticFeedback.lightImpact());

    try {
      if (!mounted) return;

      final historyController = ref.read(
        scanHistoryControllerProvider.notifier,
      );
      final ownerUid = ref.read(authStateProvider).valueOrNull?.uid ?? '';
      final lookupFuture = ref.read(productDetailProvider(scan.value).future);
      ref.read(recentScansProvider.notifier).recordScan(scan.value);
      context.push(AppRoutes.productOf(scan.value));

      String? name;
      String? imageUrl;
      SearchStatus searchStatus = SearchStatus.error;
      int scoreValue = 50;

      try {
        final product = await lookupFuture;
        name = product.name;
        imageUrl = product.imageUrl;
        final score = healthScoreCalculator.calculate(
          nutrition: product.nutrition,
          ingredients: product.ingredients,
        );
        scoreValue = score.overallScore?.toInt() ?? 50;
      } on AppFailure catch (e) {
        searchStatus = SearchStatusX.fromFailure(e);
      }

      final scanToRecord = ScanHistory(
        barcode: scan.value,
        productName: name,
        image: imageUrl,
        searchStatus: searchStatus,
        scanTime: DateTime.now().toUtc(),
        healthScore: name != null
            ? HealthScore(overallScore: scoreValue)
            : null,
        userId: ownerUid,
      );

      await historyController.record(scanToRecord);
      ref.invalidate(mergedScanHistoryProvider);
      // Increment streak counter
      ref.read(streakProvider.notifier).increment();
      unawaited(ref.read(syncQueueServiceProvider.notifier).syncNow());
      ref.invalidate(authAwareUserChoiceProvider);
      ref.invalidate(authAwareScanHistoryProvider);
    } catch (_) {
      // Best-effort: neither an unexpected lookup error nor a failing history
      // write should crash the scan loop.
    } finally {
      _processing = false;
      if (mounted && _isScannerVisible) {
        _resumePending = false;
        unawaited(_resumeIfNeeded());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _laserController.dispose();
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
          // Dimmed corners + scan frame + sweeping laser line.
          // Wrapped in a RepaintBoundary so the per-frame laser sweep only
          // recomposites this overlay layer, never the live camera feed below.
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _laserProgress,
              builder: (context, _) {
                return CustomPaint(
                  painter: _ScanFramePainter(
                    overlayColor: scheme.surface.withValues(alpha: 0.45),
                    frameColor: scheme.onSurface,
                    laserColor: scheme.onSurface.withValues(alpha: 0.9),
                    sweepProgress: _laserProgress.value,
                  ),
                );
              },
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

/// Draws the four dimmed edges, the highlighted scan frame and an animated
/// vertical laser line that sweeps top-to-bottom to signal an active scan.
class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter({
    required this.overlayColor,
    required this.frameColor,
    this.laserColor,
    this.sweepProgress = 0.0,
  });

  final Color overlayColor;
  final Color frameColor;
  final Color? laserColor;
  final double sweepProgress; // 0.0 (top) .. 1.0 (bottom)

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

    // Vertical sweeping laser line within the scan frame.
    final laser = laserColor;
    if (laser != null) {
      final laserY = frame.top + frame.height * sweepProgress;
      final laserPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            laser.withValues(alpha: 0.0),
            laser,
            laser.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(frame.left, laserY, frame.width, 2));

      // The glowing line.
      canvas.drawRect(
        Rect.fromLTWH(frame.left, laserY, frame.width, 2),
        laserPaint,
      );

      // Soft halo above & below the line for a smoother glow.
      canvas.drawRect(
        Rect.fromLTWH(frame.left, laserY - 4, frame.width, 1),
        Paint()..color = laser.withValues(alpha: 0.35),
      );
      canvas.drawRect(
        Rect.fromLTWH(frame.left, laserY + 3, frame.width, 1),
        Paint()..color = laser.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) {
    return oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.overlayColor != overlayColor ||
        oldDelegate.frameColor != frameColor ||
        oldDelegate.laserColor != laserColor;
  }
}
