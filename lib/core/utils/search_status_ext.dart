import '../errors/failure.dart';
import '../../shared/enums/search_status.dart';

/// Classifies a failed search for history color-coding.
///
/// A [NotFoundFailure] means the barcode was valid but unknown to every data
/// source → red. Any other error (network, server, parse, cache, validation)
/// is treated as a transient/operational failure → orange.
extension SearchStatusX on SearchStatus {
  /// Builds a [SearchStatus] from a failed lookup's [AppFailure].
  static SearchStatus fromFailure(AppFailure failure) =>
      failure is NotFoundFailure ? SearchStatus.notFound : SearchStatus.error;
}
