/// Central registry of Firebase Storage paths.
///
/// Mirrors the Firestore schema (`storage_paths.dart` ↔ `firestore_paths.dart`)
/// so image URLs can be resolved deterministically from a document:
/// - Product images: `products/{barcode}/{kind}.jpg`
/// - User avatars: `users/{uid}/avatar.jpg`
/// - Scan photos: `users/{uid}/scans/{scanId}.jpg`
///
/// No files are uploaded when declaring a path — the folder is created on
/// first upload.
abstract final class StoragePaths {
  StoragePaths._();

  /// Top-level product images folder.
  static const String products = 'products';

  /// Top-level user-content folder.
  static const String users = 'users';

  /// Subfolder for product packaging photos.
  static const String productImages = 'images';

  /// Folder for captured scan photos.
  static const String scans = 'scans';

  /// Product packaging image: `products/{barcode}/images/package.jpg`.
  static String productImage(String barcode) =>
      '$products/$barcode/$productImages/package.jpg';

  /// Product nutrition label image: `products/{barcode}/images/label.jpg`.
  static String productLabelImage(String barcode) =>
      '$products/$barcode/$productImages/label.jpg';

  /// User avatar image: `users/{uid}/avatar.jpg`.
  static String userAvatar(String uid) => '$users/$uid/avatar.jpg';

  /// Scan photo: `users/{uid}/scans/{scanId}.jpg`.
  static String scanImage(String uid, String scanId) =>
      '$users/$uid/$scans/$scanId.jpg';
}