import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/deep_links/deep_link_handler.dart';

void main() {
  group('DeepLinkHandler.parse', () {
    test('maps foodscout://product/{barcode} to /product/{barcode}', () {
      final uri = Uri.parse('foodscout://product/8901058000818');
      expect(DeepLinkHandler.parse(uri), '/product/8901058000818');
    });

    test('maps https://foodscout.app/product/{barcode}', () {
      final uri = Uri.parse('https://foodscout.app/product/8901058000818');
      expect(DeepLinkHandler.parse(uri), '/product/8901058000818');
    });

    test('maps foodscout://search to /search', () {
      expect(
        DeepLinkHandler.parse(Uri.parse('foodscout://search')),
        '/search',
      );
    });

    test('maps path-based search', () {
      expect(
        DeepLinkHandler.parse(Uri.parse('https://foodscout.app/search')),
        '/search',
      );
    });

    test('returns null for unsupported schemes', () {
      expect(
        DeepLinkHandler.parse(Uri.parse('https://example.com/product/1')),
        isNull,
      );
    });

    test('returns null when barcode is missing', () {
      expect(
        DeepLinkHandler.parse(Uri.parse('foodscout://product')),
        isNull,
      );
    });
  });
}
