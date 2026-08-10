import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/barcode_scanning/barcode_scanner_providers.dart';
import '../../../../services/barcode_scanning/barcode_scanner_service.dart';

/// Permission-denied recovery view for the barcode scanner.
///
/// Shown when the user denies camera access. Offers two recovery paths:
/// 1. **Retry** — restart the scan flow (re-triggers the permission request
///    if the app is still in the "don't ask again" grace period); and
/// 2. **Open settings** — jump to the OS settings page so the user can grant
///    camera access manually.
///
/// When the user returns from settings with permission granted, the OS sends
/// an `on resume` lifecycle event; the scanner feature should re-check
/// `permissionStatus` (via [BarcodeScannerService.permissionStatusStream])
/// and call [BarcodeScannerService.start] again — this widget only handles
/// the recovery *state*, not the navigation/listening wiring.
class CameraPermissionDeniedView extends ConsumerWidget {
  const CameraPermissionDeniedView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(barcodeScannerServiceProvider);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, size: 48),
            const SizedBox(height: 16),
            Text(
              'Camera permission needed',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Scout Analysis scans product barcodes with your camera. '
              'Please allow camera access to continue.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openSettings(),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Open settings'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => service.start(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSettings() => AppSettings.openAppSettings();
}