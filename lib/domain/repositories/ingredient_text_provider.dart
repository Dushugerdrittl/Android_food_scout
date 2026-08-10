import 'dart:io';

import '../../core/utils/result.dart';
import '../../models/ingredient.dart';

/// Contract for extracting the ingredient list from a photo.
///
/// Lives in `domain/repositories/` so presentation depends on an interface,
/// not a vendor SDK. Implementations perform **on-device OCR** (Google ML Kit
/// text recognition) followed by deterministic, rule-based structuring into
/// [Ingredient] models — no cloud calls, no AI/LLM parsing (ADR-15
/// vendor-wrapper rule + product constraint).
///
/// The returned list contains one [Ingredient] per detected ingredient in
/// label order. Cleanup is fully deterministic:
/// - duplicate lines/entries are removed
/// - whitespace runs are normalized
/// - quantity annotations (`(50%)`, `2% or less`, `*`) are stripped
///
/// Failures surface as [AppFailure] subtypes wrapped in a [Result]:
/// - [VisionFailure]  — image could not be read, OCR engine error, or no text
///   recognized in the image
/// - [ParseFailure]   — text was recognized but could not be structured
abstract interface class IngredientTextProvider {
  /// Extracts and structures the ingredient list from the captured product
  /// photo.
  ///
  /// Returns [Success] with the parsed [Ingredient] list when text is
  /// recognized and structured, or a [VisionFailure] / [ParseFailure] as
  /// described above.
  Future<Result<List<Ingredient>>> extractIngredients(File image);
}