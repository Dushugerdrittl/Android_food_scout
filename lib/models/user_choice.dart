import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_choice.freezed.dart';
part 'user_choice.g.dart';

/// Part 3: A single scanned product choice with its score and metadata.
///
/// Stored in Hive for offline persistence; used to build user's scan history
/// and personalized insights about their food choices over time.
@freezed
abstract class UserChoice with _$UserChoice {
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory UserChoice({
    /// Unique identifier (e.g., barcode or UUID).
    required String id,

    /// Product name at time of scan.
    required String productName,

    /// Health score (0–100) at time of scan.
    required int score,

    /// Ingredient risk level (high/moderate/low).
    required String riskLevel,

    /// Timestamp of the scan.
    required DateTime scannedAt,

    /// Optional notes or tags (e.g., "breakfast", "snack").
    String? notes,
  }) = _UserChoice;

  factory UserChoice.fromJson(Map<String, dynamic> json) =>
      _$UserChoiceFromJson(json);
}
