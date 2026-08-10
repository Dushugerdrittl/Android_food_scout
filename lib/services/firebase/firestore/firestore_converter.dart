/// Bidirectional serializer between Firestore documents and domain models.
///
/// Firestore stores data as `Map<String, dynamic>`. Converters isolate that
/// vendor format from the rest of the app: repositories/datasources call
/// [fromMap]/[toMap] and never touch Firestore's raw data shape.
///
/// These converters intentionally contain **no business logic** — they only
/// translate field names/types between the two representations.
abstract interface class FirestoreConverter<T> {
  /// Deserializes a Firestore document map into a domain model.
  ///
  /// Throws [FormatException] (or a typed parse error) when the map does not
  /// match the expected schema. Callers translate that into a [ParseFailure].
  T fromMap(Map<String, dynamic> map, {String? documentId});

  /// Serializes a domain model into a Firestore-compatible document map.
  ///
  /// Field values must be Firestore-supported types (String, num, bool,
  /// List, Map, Timestamp, GeoPoint, DocumentReference). Use
  /// [DateTime] → `Timestamp` conversion in the implementation.
  Map<String, dynamic> toMap(T model);
}