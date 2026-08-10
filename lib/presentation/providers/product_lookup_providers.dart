import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../models/product.dart';
import '../../services/open_food_facts/open_food_facts_providers.dart';
import '../../services/product_lookup/product_lookup_providers.dart';

/// Resolves a product by barcode through the offline-first pipeline
/// (device cache → Firestore → Open Food Facts).
///
/// Throws the underlying [AppFailure] so consumers see an [AsyncError] whose
/// `.error` can be pattern-matched (`NotFoundFailure`, `NetworkFailure`, …).
final productDetailProvider =
    FutureProvider.autoDispose.family<Product, String>((ref, barcode) async {
  final result =
      await ref.watch(productLookupServiceProvider).lookupBarcode(barcode);
  return switch (result) {
    Success(:final value) => value,
    Failure(:final error) => throw error,
  };
});

/// Text search against the product data provider (Open Food Facts).
///
/// Returns an empty list for a blank query; throws the underlying
/// [AppFailure] on network/server/parse errors.
final productSearchProvider =
    FutureProvider.autoDispose.family<List<Product>, String>((ref, query) async {
  final term = query.trim();
  if (term.isEmpty) return const <Product>[];
  final result = await ref.watch(productDataProvider).searchProduct(term);
  return switch (result) {
    Success(:final value) => value,
    Failure(:final error) => throw error,
  };
});
