import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth/auth_service.dart';
import '../../services/firebase/firestore/choice_history_service.dart';

/// Provides access to the [ChoiceHistoryService] for syncing user scans to Firebase.
final choiceHistoryServiceProvider = Provider<ChoiceHistoryService>((ref) {
  return ChoiceHistoryService(
    firestore: FirebaseFirestore.instance,
    authService: FirebaseAuthServiceAdapter(),
  );
});
