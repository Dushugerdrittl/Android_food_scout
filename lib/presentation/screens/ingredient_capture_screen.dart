import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/result.dart';
import '../../models/ingredient.dart';
import '../../shared/enums/ingredient_source.dart';
import '../../presentation/providers/ingredient_capture_providers.dart';

/// Ingredient-capture screen: photo -> OCR -> editable ingredient list -> submit.
///
/// Flow:
/// 1. User taps "Capture ingredients" on a product with missing data.
/// 2. Opens camera (or gallery) to photograph the ingredient label.
/// 3. On-device OCR (ML Kit) extracts text and parses into structured ingredients.
/// 4. User reviews/edits the parsed list + product name.
/// 5. Submits -> saved as user-submitted (unverified) to Firestore + local cache.
/// 6. Returns to product detail, now showing the captured ingredients.
class IngredientCaptureScreen extends ConsumerStatefulWidget {
  const IngredientCaptureScreen({
    super.key,
    required this.barcode,
    this.initialProductName,
  });

  final String barcode;
  final String? initialProductName;

  @override
  ConsumerState<IngredientCaptureScreen> createState() =>
      _IngredientCaptureScreenState();
}

class _IngredientCaptureScreenState extends ConsumerState<IngredientCaptureScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ingredientsController = TextEditingController();

  File? _image;
  List<Ingredient> _ingredients = [];
  bool _isProcessing = false;
  String? _error;
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialProductName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85,
    );
    if (xFile == null) return;

    setState(() {
      _image = File(xFile.path);
      _error = null;
    });
    await _processImage(_image!);
  }

  Future<void> _processImage(File image) async {
    setState(() => _isProcessing = true);
    final controller = ref.read(ingredientCaptureControllerProvider);
    final result = await controller.extractFromImage(image);

    setState(() => _isProcessing = false);

    switch (result) {
      case Success(:final value):
        if (value.isEmpty) {
          setState(() => _error = 'No ingredients could be recognized. Try a clearer photo.');
        } else {
          _ingredients = value;
          _ingredientsController.text = value.map((i) => i.name).join(', ');
        }
      case Failure(:final error):
        final msg = error.message;
        setState(() => _error = msg);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ingredients.isEmpty) {
      setState(() => _error = 'Please capture ingredients first');
      return;
    }

    setState(() => _isProcessing = true);
    final controller = ref.read(ingredientCaptureControllerProvider);
    final result = await controller.submit(
      barcode: widget.barcode,
      productName: _nameController.text.trim(),
      ingredients: _ingredients,
    );

    if (!mounted) return;
    setState(() => _isProcessing = false);

    switch (result) {
      case Success(:final value):
        _hasSubmitted = true;
        if (mounted) {
          context.pop(value);
        }
      case Failure(:final error):
        final msg = error.message;
        setState(() => _error = msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_hasSubmitted,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _hasSubmitted) {
          context.pop(result);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Capture Ingredients'),
          leading: _hasSubmitted ? null : IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.pop(),
          ),
        ),
        body: _isProcessing
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Image preview
                    if (_image != null) ...[
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_image!, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: const Text('Retake'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text('Gallery'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      // Initial capture prompt
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.document_scanner_rounded,
                              size: 64,
                              color: scheme.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Photograph the ingredient label',
                              style: textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Make sure the ingredients list is well-lit and in focus.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => _pickImage(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_rounded),
                                  label: const Text('Camera'),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton.icon(
                                  onPressed: () => _pickImage(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library_rounded),
                                  label: const Text('Gallery'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline_rounded, color: scheme.onErrorContainer),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (_ingredients.isNotEmpty) ...[
                      const SizedBox(height: 16),

                      // Product name (editable)
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Product name',
                          prefixIcon: Icon(Icons.label_rounded),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? 'Product name is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Ingredients list (editable)
                      Text(
                        'Ingredients (tap to edit)',
                        style: textTheme.titleSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _ingredientsController,
                        maxLines: 5,
                        minLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Comma-separated ingredient names',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.list_alt_rounded),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'At least one ingredient is required';
                          }
                          return null;
                        },
                        onChanged: (v) {
                          // Re-parse comma-separated list into Ingredient objects
                          _ingredients = v
                              .split(',')
                              .map((e) => e.trim())
                              .where((e) => e.isNotEmpty)
                              .map((name) => Ingredient(
                                    id: name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-'),
                                    name: name,
                                    source: IngredientSource.userSubmitted,
                                  ))
                              .toList();
                        },
                      ),
                      const SizedBox(height: 16),

                      // Submit button
                      FilledButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('Save ingredients'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Disclaimer
                      Text(
                        'Submitted ingredients will be saved as unverified user contributions. '
                        'They help other users but are not reviewed by our team.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
