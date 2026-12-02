/// Parses incoming route URIs (custom scheme or https app-link) into internal
/// GoRouter paths so a share/notification can open a product assessment.
///
/// Supported:
/// - `foodscout://product/{barcode}`
/// - `foodscout://foodscout.app/product/{barcode}`
/// - `https://foodscout.app/product/{barcode}`
/// - `foodscout://search` (and `/search` path)
class DeepLinkHandler {
  const DeepLinkHandler._();

  static const String scheme = 'foodscout';
  static const String httpsHost = 'foodscout.app';

  /// Returns the mapped in-app path, or `null` when [uri] is not a Food Scout
  /// deep link. Callers should leave routing unchanged on `null`.
  static String? parse(Uri uri) {
    if (!_isFoodScoutUri(uri)) return null;

    final hostAction = uri.host.toLowerCase();
    final segments = uri.pathSegments
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // Host-as-action: foodscout://product/{barcode}
    if (hostAction == 'product') {
      if (segments.isEmpty) return null;
      return _productPath(segments.first);
    }
    if (hostAction == 'search') {
      return '/search';
    }

    // Path-based: …/product/{barcode} or …/search
    if (segments.isEmpty) return null;
    if (segments.first == 'product') {
      if (segments.length < 2) return null;
      return _productPath(segments[1]);
    }
    if (segments.first == 'search') {
      return '/search';
    }

    return null;
  }

  static bool _isFoodScoutUri(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme == DeepLinkHandler.scheme) return true;
    if (scheme == 'https' && uri.host.toLowerCase() == httpsHost) return true;
    return false;
  }

  static String? _productPath(String barcode) {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    return '/product/$trimmed';
  }
}
