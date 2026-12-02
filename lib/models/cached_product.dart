import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/entities/dietary_tag.dart';
import 'product.dart';

part 'cached_product.freezed.dart';
part 'cached_product.g.dart';

/// Snapshot of a successful product lookup stored in the local cache.
///
/// Pairs the fetched [Product] with the UTC time it was cached so the
/// [ProductCachePolicy] can decide when the entry is stale, plus an optional
/// [DietaryTag] for offline dietary filtering.
@freezed
abstract class CachedProduct with _$CachedProduct {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory CachedProduct({
    /// The cached product snapshot.
    required Product product,

    /// UTC timestamp when the lookup was cached (cache-entry metadata).
    required DateTime cachedAt,

    /// Pre-computed dietary assessment (Nova group, allergens, flags).
    /// Null when dietary analysis has not been performed yet.
    DietaryTag? dietaryTag,
  }) = _CachedProduct;

  factory CachedProduct.fromJson(Map<String, dynamic> json) =>
      _$CachedProductFromJson(json);
}