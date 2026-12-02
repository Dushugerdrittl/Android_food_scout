/// Central registry of Firestore collection and document paths.
///
/// Keeps paths in one place so schema changes (renames, moves to
/// subcollections) are single-file edits. Collections are **not** created by
/// declaring them here — Firestore creates a collection on first write.
///
/// Layout:
/// ```text
/// users/{uid}                  → AuthUser profile (documentId = uid)
/// products/{barcode}           → Product by canonical EAN-13
/// users/{uid}/scans/{scanId}   → ScanRecord history per user
/// guest_devices/{deviceId}     → Guest device tracking
/// ```
abstract final class FirestorePaths {
  FirestorePaths._();

  /// Top-level user profiles.
  static const String users = 'users';

  /// Product catalog keyed by canonical EAN-13 barcode.
  static const String products = 'products';

  /// Product-lookup cache keyed by canonical EAN-13 barcode.
  static const String productCache = 'product_cache';

  /// Per-user scan history subcollection.
  static const String scans = 'scans';

  /// Per-user app settings subcollection.
  static const String settings = 'settings';

  /// Top-level guest device tracking collection.
  static const String guestDevices = 'guest_devices';

  /// Full path to a user's scan subcollection: `users/{uid}/scans`.
  static String userScans(String uid) => '$users/$uid/$scans';

  /// Full document path for a user profile: `users/{uid}`.
  static String userDocument(String uid) => '$users/$uid';

  /// Full path for the user's favorites, streak, and dietary preferences.
  static String userSettingsDocument(String uid) => '$users/$uid/$settings/app';

  /// Full document path for a product: `products/{barcode}`.
  static String productDocument(String barcode) => '$products/$barcode';

  /// Full document path for a guest device: `guest_devices/{deviceId}`.
  static String guestDeviceDocument(String deviceId) =>
      '$guestDevices/$deviceId';
}
