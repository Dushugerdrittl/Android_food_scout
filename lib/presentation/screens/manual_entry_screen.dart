import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/utils/validators.dart';
import '../../theme/app_spacing.dart';

/// Manual barcode entry — a fallback for when the camera cannot read a
/// barcode. Validates EAN-13 checksum locally before navigating to the
/// product detail route (which performs the actual lookup).
class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final barcode = Validators.cleanBarcode(_controller.text);
    context.push(AppRoutes.productOf(barcode));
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
                  onPressed: _submit,
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Look up product'),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Where to find it: the barcode is the row of vertical '
                  'lines on the back or side of the pack, with the number '
                  'printed underneath.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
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
