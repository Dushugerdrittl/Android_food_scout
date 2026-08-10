import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'storage_service.dart';

/// Provides the single [StorageService] used app-wide.
///
/// Override in tests with a fake/mock service. Presentation and repository
/// code consume this provider; they never import `firebase_storage` directly
/// (vendor-wrapper rule, ADR-15).
///
/// **No files are uploaded at wiring time** — the service only resolves a
/// path when an upload/download method is actually invoked.
final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);