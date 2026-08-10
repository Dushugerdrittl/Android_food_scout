import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Central registry of Remote Config feature-flag keys and their local
/// defaults. Kept separate from the service so keys/defaults are reviewable
/// in one place (mirrors ADR-15 vendor-wrapper isolation).
abstract final class RemoteConfigKeys {
  RemoteConfigKeys._();

  /// Enables caching scan results in Hive for offline history.
  static const String enableOfflineCache = 'enable_offline_cache';

  /// Enables the "healthier alternatives" suggestion panel on product pages.
  static const String enableAlternatives = 'enable_alternatives';

  /// Enables image upload to Firebase Storage (product photos).
  static const String enableImageUpload = 'enable_image_upload';

  /// Enables ML Kit OCR text recognition for ingredient labels.
  static const String enableOcr = 'enable_ocr';

  /// Enables Google/email sign-in (vs anonymous-only mode).
  static const String enableEmailPasswordAuth = 'enable_email_password_auth';

  /// Local defaults, seeded via `setDefaults` — the app works fully offline
  /// before the first remote fetch succeeds.
  static Map<String, dynamic> defaults() => {
        enableOfflineCache: true,
        enableAlternatives: true,
        enableImageUpload: false,
        enableOcr: true,
        enableEmailPasswordAuth: false,
      };
}

/// High-level, reusable wrapper around Firebase Remote Config.
///
/// Lives in `services/remote_config/` per the vendor-wrapper rule (ADR-15):
/// no feature/presentation/repository code ever imports
/// `firebase_remote_config` directly — callers use the typed getters below
/// and stay decoupled from the SDK.
///
/// **Best-effort**: a failed fetch is non-fatal — the service falls back to
/// the seeded local defaults. Per the integration requirements, **no flag
/// is consumed at construction or wiring time**; feature code reads these
/// getters once consumption is wired in a later phase.
class RemoteConfigService {
  RemoteConfigService({FirebaseRemoteConfig? remoteConfig})
      : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  final FirebaseRemoteConfig _remoteConfig;

  /// Loads local defaults and kicks off a background fetch/activate.
  ///
  /// Call once from `main()` after Firebase Core is initialized. Safe to
  /// call multiple times (idempotent — `setDefaults` overwrites identical
  /// keys, and `fetchAndActivate` is cheap). Failures are swallowed.
  Future<void> loadDefaults() async {
    try {
      await _remoteConfig.setDefaults(RemoteConfigKeys.defaults());
      await _remoteConfig.fetchAndActivate();
    } on Exception {
      // Best-effort: defaults are already seeded and remain active.
    }
  }

  // ── Prepared feature flags (reads; not consumed in code paths yet) ──────

  /// Whether offline Hive caching is enabled.
  bool get offlineCacheEnabled => _bool(RemoteConfigKeys.enableOfflineCache);

  /// Whether the alternatives panel is enabled.
  bool get alternativesEnabled => _bool(RemoteConfigKeys.enableAlternatives);

  /// Whether image uploads to Storage are enabled.
  bool get imageUploadEnabled => _bool(RemoteConfigKeys.enableImageUpload);

  /// Whether ML Kit OCR is enabled.
  bool get ocrEnabled => _bool(RemoteConfigKeys.enableOcr);

  /// Whether full email/password sign-up is enabled.
  bool get emailPasswordAuthEnabled =>
      _bool(RemoteConfigKeys.enableEmailPasswordAuth);

  // ── Typed getters (internal building blocks for future flags) ───────────

  bool _bool(String key) => _remoteConfig.getBool(key);

  String string(String key) => _remoteConfig.getString(key);

  int intValue(String key) => _remoteConfig.getInt(key);

  double doubleValue(String key) => _remoteConfig.getDouble(key);

  /// Force-refreshes remote values and reports whether anything changed.
  Future<bool> refresh() async {
    try {
      return await _remoteConfig.fetchAndActivate();
    } on Exception {
      return false;
    }
  }
}