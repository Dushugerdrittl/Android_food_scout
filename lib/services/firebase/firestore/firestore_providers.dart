import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/auth_user.dart';
import '../../../models/product.dart';
import '../../../domain/entities/scan_record.dart';
import '../../../models/guest_device.dart';
import 'converters/auth_user_converter.dart';
import 'converters/product_converter.dart';
import 'converters/scan_record_converter.dart';
import 'converters/guest_device_converter.dart';
import 'firestore_paths.dart';
import 'firestore_service.dart';

/// Provides the single [FirestoreService] used app-wide.
///
/// Override in tests with a fake/mock service. Presentation and repository
/// code consume this provider; they never import `cloud_firestore` directly
/// (vendor-wrapper rule, ADR-15).
final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);

/// Typed `users` collection (profile documents keyed by auth UID).
final usersCollectionProvider = Provider<FirestoreCollection<AuthUser>>(
  (ref) => ref.watch(firestoreServiceProvider).collection(
        FirestorePaths.users,
        const AuthUserConverter(),
      ),
);

/// Typed `products` collection (catalog keyed by EAN-13 barcode).
final productsCollectionProvider = Provider<FirestoreCollection<Product>>(
  (ref) => ref.watch(firestoreServiceProvider).collection(
        FirestorePaths.products,
        const ProductConverter(),
      ),
);

/// Typed `guest_devices` collection (guest device tracking).
final guestDevicesCollectionProvider = Provider<FirestoreCollection<GuestDevice>>(
  (ref) => ref.watch(firestoreServiceProvider).collection(
        FirestorePaths.guestDevices,
        const GuestDeviceConverter(),
      ),
);

/// Typed `users/{uid}/scans` subcollection handle factory.
///
/// Returns a per-user collection for [uid] (scan history). Unlike the
/// top-level collections (single shared handle), scans are scoped per user,
/// so callers create the handle with `ref.watch(...)(uid)`.
final userScansCollectionProvider =
    Provider<FirestoreCollection<ScanRecord> Function(String uid)>(
  (ref) {
    final service = ref.watch(firestoreServiceProvider);
    return (String uid) => service.collection(
          FirestorePaths.userScans(uid),
          const ScanRecordConverter(),
        );
  },
);