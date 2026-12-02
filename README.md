# Food Scout (Scout Analysis)

> **Know what you eat** — scan a packaged-food barcode, get a plain-language health
> analysis, and find healthier alternatives. Built for Indian consumers.

Food Scout is an Android-first Flutter app that turns any packaged-food barcode into
an actionable health assessment. It recognises ingredients from the label (with OCR
fallback), cross-references them against Open Food Facts, and produces a transparent
health score with specific positives, warnings and recommendations.

## Features

- **📷 Barcode scanning** — real-time camera scanning (ML Kit via `mobile_scanner`)
  with EAN-13 validation and a scan gate to prevent duplicate spam.
- **🧾 Ingredient OCR** — on-device text recognition (Google ML Kit) reads the
  ingredient list straight from the label when the database has no entry.
- **🔎 Product lookup** — offline-first pipeline: Hive on-device cache → Firestore →
  Open Food Facts, with graceful degradation when offline.
- **🩺 Health score** — transparent per-product score built from nutrition data, with
  positives, warnings and actionable recommendations
  (`lib/presentation/utils/health_score_calculator.dart`).
- **📚 Scan history** — local-first history with optional per-user Firebase sync.
- **👤 Accounts** — anonymous and Google sign-in (Firebase Auth).
- **🗄️ Offline-first** — Hive key-value cache plus connectivity-aware fallbacks; the
  app launches and scans even without a network or Firebase.

## Tech Stack

| Category | Choice |
|---|---|
| Framework | Flutter (stable) + Dart 3 |
| Platforms | Android-first (`minSdk 23+`) |
| State management | Riverpod (`flutter_riverpod` + codegen) |
| Navigation | GoRouter |
| Networking | Dio |
| Models | Freezed + json_serializable (codegen) |
| Local cache | Hive + `hive_flutter` |
| Barcode scanning | `mobile_scanner` (ML Kit-backed) |
| OCR | Google ML Kit text recognition |
| Backend | Firebase (Auth, Firestore, Storage, Analytics, Crashlytics, Remote Config, App Check) |
| Environment | `flutter_dotenv` |

## Architecture

Clean-architecture-style layering with feature-first organisation. The full rationale
is documented in [`SCOUT_ANALYSIS_ARCHITECTURE.md`](SCOUT_ANALYSIS_ARCHITECTURE.md).

```
lib/
├── app/                  # App root + GoRouter config
├── core/                 # Cross-cutting: config, constants, errors, network (Dio), utils
├── data/                 # Firestore repository contracts + implementations
├── domain/               # Entities + repository interfaces (auth, OCR, product data)
├── models/               # Freezed models (Product, Nutrition, Ingredient, HealthScore, ScanHistory)
├── presentation/         # Screens, providers, widgets, health-score calculator
├── services/             # Firebase, barcode scanning, cache, OCR, product lookup + provider wrappers
├── shared/               # Shared enums
├── theme/                # Material 3 light/dark themes, brand tokens
└── firebase_options.dart # Generated Firebase config
```

## Getting Started

### Prerequisites

- Flutter stable (3.44+ / Dart 3.12+) — [install Flutter](https://docs.flutter.dev/get-started/install)
- Android SDK with a device/emulator or a connected Android phone

### Setup

```bash
# 1. Install dependencies
flutter pub get

# 2. Environment variables — copy the template and fill in real values
copy assets\env\.env.example assets\env\.env
#    → set GOOGLE_MLKIT_API_KEY (optional), APP_ENV, API_TIMEOUT_SECONDS

# 3. Run the app
flutter run
```

### Firebase

`android/app/google-services.json` and `lib/firebase_options.dart` are already
checked in for the `scout-analysis-app` project. To re-point at a different Firebase
project:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Firestore collection schemas are documented in
[`docs/firestore_collections.md`](docs/firestore_collections.md).

Guest scan history is copied to an existing account by the authenticated
Cloud Functions in `functions/`. Before enabling account switching with scan
migration, install and deploy the backend from the repository root:

```bash
cd functions
npm ci
npm test
cd ..
firebase deploy --only functions
```

Functions run on Node.js 22 in `us-central1`. Deployment requires the Firebase
CLI, a Node.js 22 runtime, and a Firebase project on the Blaze plan with billing
enabled. Until these functions are deployed, the app cancels guest-to-account
switches rather than switching identities without protecting guest scans.

## Testing

```bash
flutter analyze   # static analysis (no issues expected)
flutter test      # full suite (models, services, offline cache, screens, …)
```

Cloud Functions can be built and tested independently:

```bash
cd functions
npm ci
npm test
npm run test:emulator  # authenticated end-to-end migration test
```

The emulator test uses only the `demo-food-scout` project ID and local Auth,
Firestore, and Functions emulators; it does not access production data.

Firestore security rules can be tested locally with the Firebase Emulator:

```bash
cd tools/firestore-rules-tests
npm install
npm test
```

The emulator uses a demo project ID and does not access production data. The
Firebase CLI and Java runtime must be available on `PATH`.

## Building

```bash
flutter build apk --debug    # debug APK
flutter build apk --release  # release APK (sign with your own keystore)
```

## Docs

- [`SCOUT_ANALYSIS_ARCHITECTURE.md`](SCOUT_ANALYSIS_ARCHITECTURE.md) — architecture blueprint & ADRs
- [`docs/firestore_collections.md`](docs/firestore_collections.md) — Firestore schemas
