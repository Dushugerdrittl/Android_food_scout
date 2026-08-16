import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/ingredient_text_provider.dart';
import '../../models/ingredient.dart';
import '../../models/product.dart';
import '../../services/ingredient_text/ingredient_text_providers.dart';
import '../../services/product_lookup/product_lookup_providers.dart';
import '../../services/product_lookup/product_lookup_service.dart';
import '../../shared/enums/ingredient_source.dart';
import '../../shared/enums/product_identification_status.dart';
import '../../shared/enums/verification_status.dart';

/// Submits a user-captured ingredient list for a product.
///
/// The product is persisted with `ingredientSource = userSubmitted` and
/// `verificationStatus = unverified`, so it improves future scans for everyone
/// but is clearly flagged as not-yet-reviewed. It is written through the same
/// [ProductLookupService] pipeline (Firestore + on-device cache) as a regular
/// lookup result, keeping offline-first semantics identical.
///
/// Returns [Success] with the saved [Product] on success, or an [AppFailure]
/// (network/parse/persistence) on failure.
final ingredientCaptureControllerProvider =
    Provider<IngredientCaptureController>((ref) {
  return IngredientCaptureController(
    ingredientTextProvider: ref.watch(ingredientTextProvider),
    productLookupService: ref.watch(productLookupServiceProvider),
  );
});

/// Controller backing the ingredient-capture flow: OCR + persistence.
class IngredientCaptureController {
  const IngredientCaptureController({
    required this._ingredientTextProvider,
    required this._productLookupService,
  });

  final IngredientTextProvider _ingredientTextProvider;
  final ProductLookupService _productLookupService;

  /// Runs on-device OCR on a captured label photo and returns the structured
  /// ingredient list (still editable by the user afterwards).
  Future<Result<List<Ingredient>>> extractFromImage(File image) =>
      _ingredientTextProvider.extractIngredients(image);

  /// Persists [ingredients] for [barcode] under [productName], stamped as a
  /// user-submitted, unverified contribution.
  ///
  /// If a product record already exists for the barcode, its non-ingredient
  /// fields (name, brand, image, nutrition) are preserved and only the
  /// ingredient data is upgraded with the user submission. A `scoutVerified`
  /// record is never downgraded — its `verificationStatus` is left intact.
  Future<Result<Product>> submit({
    required String barcode,
    required String productName,
    required List<Ingredient> ingredients,
  }) async {
    if (barcode.trim().isEmpty) {
      return const Failure(ValidationFailure('Barcode must not be empty'));
    }
    if (productName.trim().isEmpty) {
      return const Failure(ValidationFailure('Product name is required'));
    }
    if (ingredients.isEmpty) {
      return const Failure(ValidationFailure('No ingredients to save'));
    }

    // Best-effort: reuse any existing product record (name/brand/image/etc.)
    // so we only layer the user-submitted ingredient data on top.
    final existing = await _productLookupService.lookupBarcode(barcode);
    final base = switch (existing) {
      Success(:final value) => value,
      // No prior record (or lookup error) — start fresh from what the user gave.
      Failure() => null,
    };

    final now = DateTime.now().toUtc();
    final wasVerified =
        base?.verificationStatus == VerificationStatus.verified;

    final product = (base ??
            Product(
              barcode: barcode,
              name: productName.trim(),
              identificationStatus: ProductIdentificationStatus.found,
            ))
        .copyWith(
      name: productName.trim(),
      ingredients: ingredients,
      ingredientSource: IngredientSource.userSubmitted,
      // Never downgrade a Scout-verified record to unverified.
      verificationStatus: wasVerified
          ? VerificationStatus.verified
          : VerificationStatus.pending,
      confidence: ingredients.isNotEmpty ? 0.5 : null,
      ingredientLastUpdated: now,
      updatedAt: now,
      createdAt: base?.createdAt ?? now,
    );

    return _productLookupService.saveUserSubmission(product);
  }
}
