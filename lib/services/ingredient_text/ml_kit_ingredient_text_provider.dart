import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/ingredient_text_provider.dart';
import '../../models/ingredient.dart';
import 'ingredient_text_normalizer.dart';
import 'ingredient_text_parser.dart';

/// On-device OCR adapter backed by Google ML Kit text recognition.
///
/// Implements [IngredientTextProvider] (ADR-15 vendor-wrapper rule): the rest
/// of the app sees only the domain contract and structured [Ingredient]
/// models. No cloud calls, no AI/LLM parsing — recognition, normalization and
/// structuring happen entirely on-device with deterministic rules.
///
/// The recognizer is injected so tests can substitute a fake; by default a
/// latin-script recognizer is created (ingredient labels are predominantly
/// English/Romanised).
class MlKitIngredientTextProvider implements IngredientTextProvider {
  MlKitIngredientTextProvider({TextRecognizer? recognizer})
      : _recognizer =
            recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<Result<List<Ingredient>>> extractIngredients(File image) async {
    if (!image.existsSync()) {
      return const Failure<List<Ingredient>>(
        VisionFailure('Image file not found.'),
      );
    }

    final InputImage inputImage;
    try {
      inputImage = InputImage.fromFilePath(image.path);
    } catch (_) {
      return const Failure<List<Ingredient>>(
        VisionFailure('Image could not be read by the OCR engine.'),
      );
    }

    try {
      final recognized = await _recognizer.processImage(inputImage);

      final text = normalizeRecognizedText(
        recognized.blocks.map((block) => block.text).toList(),
      );

      if (text.isEmpty) {
        return const Failure<List<Ingredient>>(
          VisionFailure('No text recognized in the image.'),
        );
      }

      final ingredients = parseIngredientText(text);
      if (ingredients.isEmpty) {
        return const Failure<List<Ingredient>>(
          ParseFailure('Text was recognized but no ingredients could be parsed.'),
        );
      }

      return Success(ingredients);
    } catch (e) {
      return Failure<List<Ingredient>>(
        VisionFailure('Text recognition failed: ${e.toString()}'),
      );
    }
  }

  /// Releases the native text-recognizer resources.
  Future<void> close() => _recognizer.close();
}