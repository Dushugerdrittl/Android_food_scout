/// Product identification status in the database/lookup.
enum ProductIdentificationStatus {
  /// Product was found in the database.
  found,

  /// Product was not found in the database.
  notFound,

  /// Unknown identification status.
  unknown,
}