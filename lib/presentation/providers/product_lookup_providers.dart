import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/health_score.dart';
import '../../models/product.dart';
import '../../services/product_lookup/product_lookup_providers.dart';
import '../utils/health_score_calculator.dart';

/// Resolves a product by barcode through the offline-first pipeline
/// (device cache → Firestore → provider chain).
///
/// Throws the underlying [AppFailure] so consumers see an [AsyncError] whose
/// `.error` can be pattern-matched (`NotFoundFailure`, `NetworkFailure`, …).
final productDetailProvider = FutureProvider.autoDispose
    .family<Product, String>((ref, barcode) async {
      final result = await ref
          .watch(productLookupServiceProvider)
          .lookupBarcode(barcode);
      return switch (result) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };
    });

/// Computes the health score for a product — memoized by [barcode] so
/// recalculations only happen when the product data changes.
final healthScoreProvider = Provider.autoDispose.family<HealthScore, String>((ref, barcode) {
  final productAsync = ref.watch(productDetailProvider(barcode));
  return productAsync.whenData((product) => healthScoreCalculator.calculate(
    nutrition: product.nutrition,
    ingredients: product.ingredients,
  )).requireValue;
});

/// Text search against the offline-first pipeline: on-device cache first,
/// then the provider chain. Cached matches make search work fully offline.
///
/// Returns an empty list for a blank query; throws the underlying
/// [AppFailure] when the cache has no matches and the chain fails.
final productSearchProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, query) async {
      final term = query.trim();
      if (term.isEmpty) return const <Product>[];
      final result = await ref
          .watch(productLookupServiceProvider)
          .searchProducts(term);
      return switch (result) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };
    });
