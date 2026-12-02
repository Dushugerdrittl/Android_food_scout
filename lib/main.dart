import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'core/errors/global_error_handler.dart';
import 'core/utils/result.dart';
import 'services/app_check/app_check_service.dart';
import 'services/firebase/firebase_initializer.dart';

Future<void> main() async {
  await runZonedGuarded(() async {
    // Initialize Flutter binding.
    WidgetsFlutterBinding.ensureInitialized();
    GlobalErrorHandler.install();

  // Initialize Hive for local cache and dotenv for environment variables.
  // These must complete before the app runs to avoid race conditions.
  await Future.wait([
    Hive.initFlutter(),
    dotenv.load(fileName: 'assets/env/.env'),
  ]);

  // Bootstrap Firebase Core. Failure is intentionally **not** fatal:
  // analytics, crashlytics and cloud sync are enhancements — the app must
  // still launch offline-first when Firebase is unavailable/misconfigured.
  // See services/firebase/firebase_initializer.dart.
  final firebaseResult = await FirebaseInitializer.initialize();

  if (kDebugMode) {
    debugPrint(
      switch (firebaseResult) {
        Success() => 'Firebase Core initialized.',
        Failure(:final error) =>
          'Firebase Core init failed (non-fatal): ${error.message}',
      },
    );
  }

  // Activate Firebase App Check after Firebase Core is ready.
  // App Check protects backend resources (Firestore, Auth, Storage) from abuse
  // (billing fraud, credential stuffing, scraping). Activation is best-effort:
  // unsupported platforms (web, Windows, Linux) and failures are silently
  // skipped — the app continues to work offline-first.
  unawaited(AppCheckService().activate());

  // The ProviderScope container is where the state of our providers will be stored.
    runApp(
      const ProviderScope(child: ScoutApp()),
    );
  }, GlobalErrorHandler.onZoneError);
}
