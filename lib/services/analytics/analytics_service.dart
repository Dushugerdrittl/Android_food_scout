import 'package:firebase_analytics/firebase_analytics.dart';

/// High-level, reusable wrapper around Firebase Analytics.
///
/// Lives in `services/analytics/` per the vendor-wrapper rule (ADR-15): no
/// feature/presentation code ever imports `firebase_analytics` directly —
/// callers use these named methods and stay decoupled from the SDK.
///
/// Analytics is **best-effort**: logging failures are swallowed (never
/// surfaced to the UI). If Firebase Core was skipped at startup, calling
/// these methods is a safe no-op. Per the integration requirements, **no
/// analytics call is made by this class's construction or the provider
/// wiring** — events are only logged when a method is explicitly invoked.
///
/// All methods return `Future<void>` (fire-and-forget).
class AnalyticsService {
  AnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  // ── Screen Views ────────────────────────────────────────────────────────

  /// Logs a screen view (e.g. `'scan'`, `'product_detail'`, `'profile'`).
  ///
  /// [screenClass] defaults to the route name when not provided.
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? extraParameters,
  }) async {
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
        parameters: extraParameters,
      );
    } on Exception {
      // Best-effort: analytics must never crash the app.
    }
  }

  // ── Button Clicks ───────────────────────────────────────────────────────

  /// Logs a custom `button_click` event with a named button.
  ///
  /// Example: `logButtonClick(buttonName: 'scan_now')`.
  Future<void> logButtonClick({
    required String buttonName,
    String? screenName,
    Map<String, Object>? extraParameters,
  }) async {
    try {
      await _analytics.logEvent(
        name: 'button_click',
        parameters: {
          'button_name': buttonName,
          'screen_name': ?screenName,
          ...?extraParameters,
        },
      );
    } on Exception {
      // Best-effort.
    }
  }

  // ── Product Scans ───────────────────────────────────────────────────────

  /// Logs a barcode scan event.
  ///
  /// [resolved] indicates whether the scan produced a known [Product]
  /// (was found in the catalog/Open Food Facts) or is an unknown barcode.
  Future<void> logProductScan({
    required String barcode,
    String? productName,
    bool resolved = false,
    String? method,
    Map<String, Object>? extraParameters,
  }) async {
    try {
      await _analytics.logEvent(
        name: 'product_scan',
        parameters: {
          'barcode': barcode,
          'resolved': resolved,
          'product_name': ?productName,
          'scan_method': ?method,
          ...?extraParameters,
        },
      );
    } on Exception {
      // Best-effort.
    }
  }

  // ── Search Events ───────────────────────────────────────────────────────

  /// Logs a product search via Firebase's built-in `search` event.
  ///
  /// [searchType] may be `'scan'`, `'manual'`, or `'category'`.
  Future<void> logSearch({
    required String searchTerm,
    int? resultCount,
    String? searchType,
    Map<String, Object>? extraParameters,
  }) async {
    try {
      await _analytics.logSearch(
        searchTerm: searchTerm,
        parameters: {
          'result_count': ?resultCount,
          'search_type': ?searchType,
          ...?extraParameters,
        },
      );
    } on Exception {
      // Best-effort.
    }
  }
}