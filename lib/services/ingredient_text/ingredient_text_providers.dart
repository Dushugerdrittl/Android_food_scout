import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/ingredient_text_provider.dart';
import 'ml_kit_ingredient_text_provider.dart';

/// Provides the on-device OCR ingredient-text extractor.
///
/// Presentation consumes the [IngredientTextProvider] interface and never
/// imports the `google_mlkit_*` vendor packages (ADR-15 vendor-wrapper rule).
/// Override this in tests with a fake extraction result.
final ingredientTextProvider = Provider<IngredientTextProvider>((ref) {
  final provider = MlKitIngredientTextProvider();

  // Release the native text recognizer when the container is disposed.
  ref.onDispose(provider.close);

  return provider;
});