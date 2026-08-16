import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth/auth_service.dart';
import '../../services/firebase/firestore/scan_history_sync_service.dart';

/// Provides access to the [ScanHistorySyncService] for syncing scan history to Firebase.
final scanHistorySyncServiceProvider = Provider<ScanHistorySyncService>((ref) {
  return ScanHistorySyncService(
    firestore: FirebaseFirestore.instance,
    authService: FirebaseAuthServiceAdapter(),
  );
});
