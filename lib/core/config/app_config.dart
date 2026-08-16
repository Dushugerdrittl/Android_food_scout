import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Typed access to environment configuration loaded from `assets/env/.env`.
///
/// Every vendor SDK (Firebase, ML Kit) reads its keys through this
/// class so feature/data code never touches `String.fromEnvironment` or
/// `dotenv` directly.
class AppConfig {
  AppConfig._();

  static AppConfig? _instance;

  /// Singleton — initialized in `main()` after `dotenv.load()`.
  static AppConfig get instance => _instance ??= AppConfig._();

  String get googleMlKitApiKey => dotenv.maybeGet('GOOGLE_MLKIT_API_KEY') ?? '';

  /// Free-tier Spoonacular API key (optional). Empty = provider skipped.
  String get spoonacularApiKey => dotenv.maybeGet('SPOONACULAR_API_KEY') ?? '';

  String get appEnv => dotenv.maybeGet('APP_ENV') ?? 'dev';

  Duration get apiTimeout => Duration(
        seconds: int.tryParse(dotenv.maybeGet('API_TIMEOUT_SECONDS') ?? '') ??
            20,
      );

  bool get isProduction => appEnv == 'prod';
}