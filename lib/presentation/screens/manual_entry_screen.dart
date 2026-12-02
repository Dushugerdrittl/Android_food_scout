import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../core/utils/search_status_ext.dart';
import '../../core/utils/validators.dart';
import '../../models/health_score.dart';
import '../../models/scan_history.dart';
import '../../presentation/providers/history_providers.dart';
import '../../presentation/providers/merged_scan_history_provider.dart';
import '../../presentation/providers/sync_queue_provider.dart';
import '../../services/product_lookup/product_lookup_providers.dart';
import '../providers/auth_providers.dart';
import '../../shared/enums/search_status.dart';
import '../../theme/app_spacing.dart';

/// Manual barcode entry — a fallback for when the camera cannot read a
/// barcode. Validates EAN-13 checksum locally before navigating to the
/// product detail route (which performs the actual lookup).
class ManualEntryScreen extends ConsumerStatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);

    final barcode = Validators.cleanBarcode(_controller.text);

    // Look up the product while showing a loading state
    String? name;
    String? image;
    HealthScore? healthScore;
    SearchStatus searchStatus = SearchStatus.found;

    try {
      final productResult = await ref.read(productLookupServiceProvider).lookupBarcode(barcode);
      switch (productResult) {
        case Success(:final value):
          final product = value;
          name = product.name;
          image = product.imageUrl;
        case Failure(:final error):
          searchStatus = SearchStatusX.fromFailure(error);
      }
    } on AppFailure catch (e) {
      searchStatus = SearchStatusX.fromFailure(e);
    }

    // Record the search in history
    final scanToRecord = ScanHistory(
      userId: ref.read(currentUserProvider)?.uid ?? '',
      barcode: barcode,
      productName: name,
      image: image,
      healthScore: healthScore,
      searchStatus: searchStatus,
      scanTime: DateTime.now().toUtc(),
    );
    await ref.read(scanHistoryControllerProvider.notifier).record(scanToRecord);
    ref.invalidate(mergedScanHistoryProvider);
    unawaited(ref.read(syncQueueServiceProvider.notifier).syncNow());

    if (!mounted) return;

    // Navigate to product detail screen
    context.pushReplacement(AppRoutes.productOf(barcode));

    setState(() => _isLoading = false);
  }

  String? _validate(String? value) {
    final barcode = Validators.cleanBarcode(value ?? '');
    if (barcode.isEmpty) return 'Enter the barcode number';
    if (barcode.length != 13) return 'EAN-13 barcodes have exactly 13 digits';
    if (!Validators.isValidEan13(barcode)) {
      return 'This barcode fails the checksum check — please re-check it';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Enter barcode manually')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.edit_note_rounded, size: 56, color: scheme.primary),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Type the 13-digit barcode printed on the label',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 13,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Barcode (EAN-13)',
                    hintText: 'e.g. 8901058202540',
                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  validator: _validate,
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: _isLoading ? null : _submit,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search_rounded),
                  label: Text(_isLoading ? 'Looking up...' : 'Look up product'),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Where to find it: the barcode is the row of vertical '
                  'lines on the back or side of the pack, with the number '
                  'printed underneath.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
