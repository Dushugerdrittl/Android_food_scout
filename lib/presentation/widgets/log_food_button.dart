import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../models/product.dart';
import '../../presentation/providers/auth_providers.dart';
import '../../presentation/providers/user_choice_history_provider.dart';
import '../../theme/app_spacing.dart';
import '../utils/nutrition_portion.dart';

class LogFoodButton extends ConsumerStatefulWidget {
  const LogFoodButton({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<LogFoodButton> createState() => _LogFoodButtonState();
}

class _LogFoodButtonState extends ConsumerState<LogFoodButton> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _saving ? null : _logFood,
      icon: _saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.restaurant_rounded),
      label: const Text('Log as eaten'),
    );
  }

  Future<void> _logFood() async {
    final defaultGrams =
        NutritionPortion.servingGrams(widget.product.nutrition?.servingSize) ??
        100;
    final grams = await showDialog<double>(
      context: context,
      builder: (context) => _LogFoodDialog(
        productName: widget.product.name,
        defaultGrams: defaultGrams,
        syncsToAccount:
            ref.read(authStateProvider).valueOrNull?.hasCloudIdentity == true,
      ),
    );
    if (grams == null || !mounted) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(userChoiceHistoryProvider.notifier)
          .recordFoodConsumed(product: widget.product, grams: grams);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Added to your food log')));
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save this food log: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _LogFoodDialog extends StatefulWidget {
  const _LogFoodDialog({
    required this.productName,
    required this.defaultGrams,
    required this.syncsToAccount,
  });

  final String productName;
  final double defaultGrams;
  final bool syncsToAccount;

  @override
  State<_LogFoodDialog> createState() => _LogFoodDialogState();
}

class _LogFoodDialogState extends State<_LogFoodDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.defaultGrams == widget.defaultGrams.roundToDouble()
          ? '${widget.defaultGrams.round()}'
          : widget.defaultGrams.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Log food you ate'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.productName),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
              ],
              decoration: const InputDecoration(
                labelText: 'Amount eaten',
                suffixText: 'g',
              ),
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null ||
                    !amount.isFinite ||
                    amount <= 0 ||
                    amount > 5000) {
                  return 'Enter an amount between 0 and 5000 g';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Only this explicit entry is included in your 7-day summary. '
              '${widget.syncsToAccount ? 'Food logs sync with your account.' : 'This log stays on this device.'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, double.parse(_amountController.text.trim()));
          },
          child: const Text('Add to food log'),
        ),
      ],
    );
  }
}
