import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';

/// High-level, typed access to Firebase Storage.
///
/// Lives in `services/firebase/storage/` per the vendor-wrapper rule
/// (ADR-15): no feature/presentation/repository code ever imports
/// `firebase_storage` directly. Repositories/use-cases call the prepared
/// [uploadBytes]/[uploadFile]/[downloadUrl]/[downloadBytes] methods and only
/// ever see [Result].
///
/// **No files are uploaded by this class at construction or by the provider
/// wiring** — paths are only resolved when a method is invoked. The methods
/// below are fully implemented so the next phase (e.g. product photo capture)
/// can call them without changing the service.
///
/// Failures are returned as [Result] (single error-retry UI pattern, ADR-14).
class StorageService {
  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  // ── Upload (prepared — not invoked in this phase) ────────────────────────

  /// Uploads raw image [bytes] to [path] with content type `image/jpeg`.
  ///
  /// Returns the public download URL on success. Set [contentType] to
  /// `image/png` when uploading PNG data.
  Future<Result<String>> uploadBytes(
    String path,
    Uint8List bytes, {
    String contentType = 'image/jpeg',
    Map<String, String>? metadata,
  }) async {
    try {
      final ref = _storage.ref(path);
      final uploadTask = ref.putData(
        bytes,
        SettableMetadata(
          contentType: contentType,
          customMetadata: metadata,
        ),
      );
      await uploadTask;
      final url = await ref.getDownloadURL();
      return Success(url);
    } on FirebaseException catch (error) {
      return Failure(StorageFailure(_message(error)));
    } catch (error) {
      return Failure(StorageFailure('Storage upload failed: $error'));
    }
  }

  /// Uploads an image [file] (e.g. from the camera or gallery) to [path].
  ///
  /// Returns the public download URL on success.
  Future<Result<String>> uploadFile(
    String path,
    File file, {
    String contentType = 'image/jpeg',
    Map<String, String>? metadata,
  }) async {
    try {
      final ref = _storage.ref(path);
      final uploadTask = ref.putFile(
        file,
        SettableMetadata(
          contentType: contentType,
          customMetadata: metadata,
        ),
      );
      await uploadTask;
      final url = await ref.getDownloadURL();
      return Success(url);
    } on FirebaseException catch (error) {
      return Failure(StorageFailure(_message(error)));
    } catch (error) {
      return Failure(StorageFailure('Storage upload failed: $error'));
    }
  }

  // ── Download (prepared for the image-display phase) ──────────────────────

  /// Returns the public download URL for [path].
  ///
  /// Use this to feed `Image.network`/`CachedNetworkImage`. The URL is
  /// short-lived; call again to refresh.
  Future<Result<String>> downloadUrl(String path) async {
    try {
      final url = await _storage.ref(path).getDownloadURL();
      return Success(url);
    } on FirebaseException catch (error) {
      return Failure(StorageFailure(_message(error)));
    } catch (error) {
      return Failure(StorageFailure('Storage download failed: $error'));
    }
  }

  /// Downloads the raw bytes at [path] into memory.
  ///
  /// Cap [maxSizeBytes] to bound memory usage (default 5 MB).
  Future<Result<Uint8List>> downloadBytes(
    String path, {
    int maxSizeBytes = 5 * 1024 * 1024,
  }) async {
    try {
      final bytes = await _storage.ref(path).getData(maxSizeBytes);
      if (bytes == null) {
        return Failure(
          const StorageFailure('The image exceeds the download size limit.'),
        );
      }
      return Success(bytes);
    } on FirebaseException catch (error) {
      return Failure(StorageFailure(_message(error)));
    } catch (error) {
      return Failure(StorageFailure('Storage download failed: $error'));
    }
  }

  // ── Metadata / deletion (supporting operations) ──────────────────────────

  /// Fetches metadata for [path] — useful to check existence before display.
  Future<Result<FullMetadata>> metadata(String path) async {
    try {
      final meta = await _storage.ref(path).getMetadata();
      return Success(meta);
    } on FirebaseException catch (error) {
      return Failure(StorageFailure(_message(error)));
    } catch (error) {
      return Failure(StorageFailure('Storage metadata failed: $error'));
    }
  }

  /// Deletes the object at [path]. No-op when it does not exist.
  Future<Result<void>> delete(String path) async {
    try {
      await _storage.ref(path).delete();
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(StorageFailure(_message(error)));
    } catch (error) {
      return Failure(StorageFailure('Storage delete failed: $error'));
    }
  }

  String _message(FirebaseException error) {
    final detail = error.message ?? '';
    return switch (error.code) {
      'object-not-found' => 'The image was not found in storage.',
      'permission-denied' => 'You do not have permission to access this file.',
      'unavailable' => 'Storage is temporarily unavailable. Try again.',
      'invalid-argument' => 'The storage request was invalid.',
      _ => 'Storage error (${error.code})${detail.isEmpty ? '' : ': $detail'}',
    };
  }
}