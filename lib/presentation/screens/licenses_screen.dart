import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

/// Third-party attributions & open-data licensing.
///
/// Food Scout relies on crowd-sourced open datasets (Open Food Facts) to
/// resolve barcodes into product data. Tap the license icon from the Profile
/// screen to view these terms at any time.
class LicensesScreen extends StatelessWidget {
  const LicensesScreen({super.key});

  static const List<({String title, String body})> _entries = [
    (
      title: 'Open Food Facts',
      body:
          'Product data (ingredients, nutrition, labels) is sourced from the '
          'Open Food Facts database, built by contributors under the Open '
          'Database Licence (ODbL) v1.0. The database contents — including '
          'product names, ingredients and photos — are additionally provided '
          'under the Creative Commons Attribution-ShareAlike (CC BY-SA) 3.0 '
          'licence, unless a contributor chose a different permissive licence '
          'for a specific item. When you share or remix this data, you must '
          'attribute Open Food Facts and share alike under the same terms.',
    ),
    (
      title: 'Google ML Kit (Text Recognition)',
      body:
          'Ingredient-list OCR is powered by Google ML Kit, distributed under '
          'the Apache License 2.0. It runs on-device for detecting damaged or '
          'hard-to-reach labels with no third-party data transfer.',
    ),
    (
      title: 'Dart & Flutter packages',
      body:
          'This app builds on the Dart and Flutter open-source SDKs and a '
          'number of third-party packages. Each dependency is distributed '
          'under its own open-source licence (BSD, MIT, Apache 2.0, etc.). '
          'Tap below to view the full, machine-generated licence list bundled '
          'with this build.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Licences & Attributions')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            color: scheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.food_bank_rounded,
                    color: scheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    'Open Food Facts',
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final entry in _entries) ...[
            _LicenseTile(title: entry.title, body: entry.body),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'For the full text of each licence, see:',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          _CopyLinkRow(
            label: 'Open Database Licence (ODbL) v1.0',
            url: AppStrings.odbLicenseUrl,
          ),
          _CopyLinkRow(label: 'CC BY-SA 3.0', url: AppStrings.ccBySaUrl),
          _CopyLinkRow(
            label: 'Open Food Facts data portal',
            url: AppStrings.openFoodFactsDataUrl,
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(context: context),
            icon: const Icon(Icons.description_outlined),
            label: const Text('View all package licenses'),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _LicenseTile extends StatelessWidget {
  const _LicenseTile({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CopyLinkRow extends StatelessWidget {
  const _CopyLinkRow({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.link_rounded, size: 20),
        title: Text(label, style: const TextStyle(color: AppColors.primary)),
        trailing: const Icon(Icons.copy_rounded, size: 18),
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: url));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('License link copied')),
            );
          }
        },
      ),
    );
  }
}
