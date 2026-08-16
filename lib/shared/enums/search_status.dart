/// Outcome of a product search (barcode scan or manual entry).
///
/// Used to color-code scan-history entries so the user can tell at a glance
/// whether a past search succeeded:
/// - [found]    → green  — the product was resolved
/// - [notFound] → red    — the barcode was valid but the product is unknown
/// - [error]    → orange — a network / parse / server / other failure
enum SearchStatus {
  found,
  notFound,
  error,
}
