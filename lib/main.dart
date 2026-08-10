import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/utils/result.dart';
import 'services/firebase/firebase_initializer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ADR-06: environment config is loaded once, before anything reads it.
  await _loadDotenv();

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

  runApp(const ProviderScope(child: ScoutApp()));
}

/// Loads `assets/env/.env`. Non-fatal: `AppConfig` reads via `maybeGet` and
/// falls back to sensible defaults when the file is absent.
Future<void> _loadDotenv() async {
  try {
    await dotenv.load(fileName: 'assets/env/.env');
  } catch (error) {
    if (kDebugMode) {
      debugPrint('dotenv load failed (non-fatal): $error');
    }
  }
}

