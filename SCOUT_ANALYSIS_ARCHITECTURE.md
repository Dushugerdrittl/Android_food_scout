# Scout Analysis — Flutter Architecture Blueprint

Production-ready architecture for an Android-first packaged-food scanner app for Indian users. This document defines the **project structure**, **dependency list**, **pubspec additions**, and the **rationale behind every architectural decision**.

> **Scope:** No UI, no screens. This is the foundation layer only.

---

## 1. Technology Stack

| Category | Choice | Version (Stable) |
|----------|--------|------------------|
| Framework | Flutter Stable | 3.x |
| Platform | Android first | minSdk 23+, target/compile latest |
| Design System | Material 3 | — |
| State Management | Riverpod (`flutter_riverpod` + code-gen) | ^2.6.1 |
| Navigation | GoRouter | ^14.6.2 |
| Networking | Dio | ^5.7.0 |
| Model Generation | Freezed + json_serializable | ^2.5.7 / ^6.8.0 |
| Environment | flutter_dotenv | ^5.2.1 |
| Local Cache | Hive + hive_flutter | ^2.2.3 |
| Barcode Scanner | mobile_scanner | ^6.0.2 |
| OCR | Google ML Kit Text Recognition | ^0.13.0 |
| Backend | Firebase (SDKs removed — Firestore/Auth pending) | Not yet added |
| Crash Reporting | Firebase Crashlytics | ^4.2.0 |
| Analytics | Firebase Analytics | ^11.3.0 |
| DI / Code-gen | Riverpod Generator + build_runner | ^2.6.3 / ^2.4.13 |

> **Note:** Pin versions via `flutter pub add <package>` to resolve the latest compatible stable versions at creation time. The versions above represent the current stable line.

---

## 2. Project Folder Structure (Clean Architecture)

```
scout_analysis/
│
├── android/                          # Android host project (Android-first)
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── AndroidManifest.xml   # CAMERA + INTERNET permissions
│   │   │   ├── kotlin/...            # MainActivity (ML Kit init)
│   │   │   └── res/                  # App icons, splash
│   │   ├── build.gradle.kts          # minSdk 23, ML Kit autoevent config
│   │   └── google-services.json      # Firebase config (drop-in)
│   │
├── ios/                              # Placeholder for future (non-priority)
│
├── lib/
│   │
│   ├── main.dart                     # Entry point: dotenv load → Firebase init → runApp
│   │
│   ├── app/
│   │   ├── app.dart                  # Root MaterialApp.router (Material 3 theme hookup)
│   │   └── routes/
│   │       └── app_router.dart       # GoRouter config (routes, guards, transitions)
│   │
│   ├── core/                         # ⚙️ Cross-cutting concerns (no feature logic)
│   │   ├── config/
│   │   │   └── app_config.dart       # Reads .env, exposes typed config (API keys, ML Kit)
│   │   ├── constants/
│   │   │   ├── app_strings.dart      # Centralized strings (EN/HI-ready)
│   │   │   ├── api_endpoints.dart    # REST endpoint names (Open Food Facts, cloud APIs)
│   │   │   └── hive_boxes.dart       # Hive box name constants
│   │   ├── errors/
│   │   │   ├── failure.dart          # Sealed Failure hierarchy (Network, Cache, Server, Parse…)
│   │   │   └── exceptions.dart       # Domain/model exceptions → Failure mapping
│   │   ├── network/
│   │   │   ├── dio_client.dart       # Configured Dio singleton + interceptors
│   │   │   ├── dio_interceptors.dart # Logging, auth token, error normalization
│   │   │   └── network_info.dart     # Connectivity wrapper (connectivity_plus)
│   │   ├── utils/
│   │   │   ├── result.dart           # Result<T> sealed type (Success/Failure; error side fixed to AppFailure)
│   │   │   ├── formatters.dart       # Volume/weight/unit normalization (per FSSAI rules)
│   │   │   └── validators.dart       # Barcode (EAN-13) checksum validation
│   │   └── extensions/
│   │       ├── context_ext.dart      # Theme/context shortcuts
│   │       └── string_ext.dart       # Case, Hindi-script helpers
│   │
│   ├── data/                         # 📦 Shared data layer (cross-feature)
│   │   ├── datasources/
│   │   │   ├── remote/
│   │   │   │   ├── remote_datasource.dart         # Cloud product lookup (Firebase-ready)
│   │   │   │   └── open_food_facts_datasource.dart # Optional enrichment via Dio
│   │   │   ├── local/
│   │   │   │   ├── hive_product_datasource.dart   # Cached product lookups
│   │   │   │   └── hive_scan_datasource.dart      # Offline scan history
│   │   │   └── vision/
│   │   │       ├── mlkit_ocr_datasource.dart      # Ingredient-list text extraction
│   │   │       └── mobile_scanner_datasource.dart # Barcode capture abstracts
│   │   ├── models/                   # Freezed JSON DTOs
│   │   │   ├── product_dto.dart
│   │   │   ├── additive_dto.dart
│   │   │   ├── scan_record_dto.dart
│   │   │   └── user_profile_dto.dart
│   │   └── repositories/
│   │       ├── product_repository_impl.dart       # Implements domain interface
│   │       ├── scan_repository_impl.dart
│   │       └── additive_repository_impl.dart
│   │
│   ├── domain/                       # 🧠 Shared domain layer (pure Dart, zero Flutter imports)
│   │   ├── entities/
│   │   │   ├── product.dart          # Business entity
│   │   │   ├── additive.dart         # Additive: E-code, name, risk-level, Hindi explanation
│   │   │   ├── scan_record.dart
│   │   │   └── user_profile.dart
│   │   ├── repositories/             # Abstract contracts (interfaces)
│   │   │   ├── product_repository.dart
│   │   │   ├── scan_repository.dart
│   │   │   └── additive_repository.dart
│   │   └── usecases/
│   │       ├── get_product_by_barcode.dart
│   │       ├── analyze_ingredients.dart           # Ingredient → additive classification
│   │       ├── get_similar_products.dart          # Healthier alternatives engine (v2)
│   │       └── save_scan_record.dart
│   │
│   ├── features/                     # 🧩 Feature modules (vertical slices)
│   │   ├── scanner/                  # Barcode + OCR capture flow
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── providers/        # scanner_provider.dart, ocr_provider.dart
│   │   │       ├── controllers/      # Riverpod controllers/notifiers
│   │   │       ├── widgets/          # Scanner overlay, capture button, torch toggle
│   │   │       └── scanner_screen.dart
│   │   │
│   │   ├── product_detail/           # Analyzed product report
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       ├── widgets/          # Additive chips, risk meter, NOVA-style grade
│   │   │       └── product_detail_screen.dart
│   │   │
│   │   ├── history/                  # Past scans (local + cloud)
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       ├── widgets/
│   │   │       └── history_screen.dart
│   │   │
│   │   ├── home/                     # Dashboard/shell landing
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       ├── widgets/
│   │   │       └── home_screen.dart
│   │   │
│   │   ├── settings/                 # Language (EN/HI), units, privacy
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       └── settings_screen.dart
│   │   │
│   │
│   ├── services/                     # 🛠️ App-level service wrappers (singletons)
│   │   ├── mlkit/
│   │   │   └── mlkit_ocr_service.dart # TextRecognizer lifecycle (release on dispose)
│   │   ├── analytics/
│   │   │   └── analytics_service.dart # FirebaseAnalytics wrapper (screen_view, scan_event…)
│   │   ├── crashlytics/
│   │   │   └── crashlytics_service.dart # Crashlytics init, log, recordError
│   │   └── cache/
│   │       └── hive_service.dart     # Hive init, box opening, TTL eviction
│   │
│   ├── shared/                       # 🔗 Shared across features (no feature deps)
│   │   ├── enums/                    # AdditiveRisk, ProcessingLevel, LanguageCode…
│   │   ├── helpers/                  # IngredientParsingHelper, ServingSizeHelper
│   │   ├── result/                   # Re-export of Result type if needed at UI level
│   │   └── mixins/                   # ValidationMixin, FormattingMixin
│   │
│   ├── theme/                        # 🎨 Material 3 theme system
│   │   ├── app_theme.dart            # ThemeData.build (light + dark, seed color)
│   │   ├── app_colors.dart           # Brand color tokens (Indian-market-friendly palette)
│   │   ├── app_typography.dart       # TextTheme (incl. Devanagari-compatible fonts)
│   │   ├── app_spacing.dart          # Spacing/radius/system tokens
│   │   └── app_shadows.dart          # Elevation tokens
│   │
│   ├── widgets/                      # 🧱 Reusable shared UI (stateless, no business logic)
│   │   ├── app_button.dart
│   │   ├── app_loading_indicator.dart
│   │   ├── app_error_retry.dart
│   │   ├── additive_risk_badge.dart
│   │   └── barcode_view.dart
│   │
│   ├── models/                       # 📄 Cross-feature shared models (Freezed)
│   │   ├── additive_analysis.dart    # Aggregated analysis result
│   │   └── scan_result.dart          # Scan payload (barcode + OCR text + image meta)
│   │
│   ├── repositories/                 # 🔌 Top-level repository barrels
│   │   └── repositories.dart         # Central export of repository contracts + impls
│   │
│   ├── data/                         # (layer already defined above — see lib/data)
│   ├── domain/                       # (layer already defined above — see lib/domain)
│   └── presentation/                 # 🌐 App-level presentation shell
│       ├── providers/
│       │   ├── app_providers.dart    # Global provider registration (theme, connectivity)
│       │   └── splash_provider.dart
│       ├── screens/
│       │   ├── splash_screen.dart    # Bootstrap: dotenv→Hive→Firebase→ML Kit→runApp
│       │   └── shell_screen.dart     # Bottom-nav shell (Home/Scan/History/Settings)
│       └── widgets/
│           └── app_shell_navigation.dart
│
│
├── assets/
│   ├── env/
│   │   └── .env                      # Secrets (Google Cloud / Firebase keys, ML Kit key)
│   ├── fonts/                        # Devanagari + Latin font files
│   └── images/                       # Brand assets, placeholder product images
│
├── test/
│   ├── core/
│   ├── data/
│   ├── domain/
│   ├── features/
│   └── services/
│
├── pubspec.yaml                      # See Section 4
├── analysis_options.yaml             # flutter_lints + custom rules
└── .env.example                      # Committed template of required env keys
```

---

## 3. Layer Responsibilities & Dependency Rules

**Clean Architecture rule enforced:** dependencies point **inward only**. `presentation → domain ← data`.

| Layer | Responsibilities | Depends On | Never Imports |
|-------|------------------|------------|---------------|
| `domain` | Entities, repository interfaces, use cases — pure business rules | Nothing (pure Dart) | Flutter, Dio, Hive |
| `data` | DTO models (Freezed), datasources (remote REST/Hive/ML Kit), repository implementations | `domain` | UI, widgets |
| `presentation` | Screens, providers, controllers, widgets | `domain`, `theme`, `widgets`, `shared` | `data` directly (only via interfaces) |
| `features` | Vertical slices combining data/domain/presentation for one feature | `core`, `shared`, `services` | Other features (unless via domain contracts) |
| `core` | Config, network, errors, utils | None (leaf) | Any feature |
| `services` | Infrastructure wrappers (Firebase, ML Kit, Hive) | `core` config | Features |
| `shared` | Enums, helpers, cross-feature utilities | Nothing | Features |
| `theme` / `widgets` / `models` | Design tokens, reusable UI, shared models | Nothing | Features |

**Why this matters for scale:**
- A feature can be **developed, tested, and even deleted in isolation**.
- Swapping the HTTP/REST backend or Hive → Drift touches only the `data` layer.
- Testability: `domain` use cases are tested with mocked repository interfaces (Mocktail) — no Flutter engine needed.

---

## 4. pubspec.yaml Additions

### 4.1 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter

  # ── State Management ────────────────────────────────
  flutter_riverpod: ^2.6.1          # Runtime for Riverpod (providers, consumers)
  riverpod_annotation: ^2.6.1       # Code-gen annotations (@riverpod, @freezed-style)

  # ── Navigation ──────────────────────────────────────
  go_router: ^14.6.2                # Declarative, deep-linkable routing

  # ── Networking ──────────────────────────────────────
  dio: ^5.7.0                       # HTTP client (interceptors, cancellation)

  # ── Model Generation ────────────────────────────────
  freezed_annotation: ^2.4.4        # Immutable model codegen annotations
  json_annotation: ^4.9.0           # JSON serialization annotations

  # ── Environment ─────────────────────────────────────
  flutter_dotenv: ^5.2.1            # Load .env at startup

  # ── Local Cache ─────────────────────────────────────
  hive: ^2.2.3                      # Pure-Dart key-value store (box engine)
  hive_flutter: ^1.1.0              # Flutter bindings (path provider integration)
  path_provider: ^2.1.5             # App documents directory for Hive files

  # ── Barcode Scanning ────────────────────────────────
  mobile_scanner: ^6.0.2            # Camera barcode detection (MLKit-backed, recyclable view)

  # ── Google ML Kit OCR ───────────────────────────────
  google_mlkit_text_recognition: ^0.14.0  # On-device ingredient text extraction

  # ── Firebase ────────────────────────────────────────
  firebase_core: ^3.8.0             # Required bootstrap for all Firebase services
  firebase_crashlytics: ^4.2.0      # Crash + non-fatal error reporting
  firebase_analytics: ^11.3.0       # Event/user-property analytics

  # ── Utilities ───────────────────────────────────────
  equatable: ^2.0.7                 # Value equality (paired with Freezed legacy)
  intl: ^0.19.0                     # Locale-aware formatting (Indian units, dates, ₹)
  logger: ^2.5.0                    # Structured debug/production logging
  connectivity_plus: ^6.1.0         # Network state → offline cache fallback
  collection: ^1.18.0               # Safe list/map helpers

  # ── Fonts (Devanagari support) ──────────────────────
  google_fonts: ^6.2.1              # Runtime font loading (Mukta, Noto Sans Devanagari)
```

### 4.2 Dev Dependencies

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0             # Lint ruleset (strict production style)

  # ── Code Generation ─────────────────────────────────
  build_runner: ^2.4.13             # Runs codegen (`dart run build_runner build -d`)
  freezed: ^2.5.7                   # Generates immutable models + copyWith + equality
  json_serializable: ^6.8.0         # Generates toJson/fromJson
  riverpod_generator: ^2.6.3        # Generates provider classes (type-safe, fewer boilerplate)
  hive_generator: ^2.0.1            # Generates TypeAdapters for Hive boxes

  # ── Testing ─────────────────────────────────────────
  mocktail: ^1.0.4                  # Mocking for domain/data layer tests
  mockito: ^5.4.4                   # Alternative for non-nullable-safe mocks
  integration_test:
    sdk: flutter
    # Required for camera-permission & scanner smoke tests on device
```

### 4.3 Flutter Section Additions

```yaml
flutter:
  uses-material-design: true

  assets:
    - assets/env/.env
    - assets/images/

  fonts:
    - family: NotoSansDevanagari
      fonts:
        - asset: assets/fonts/NotoSansDevanagari-Regular.ttf
        - asset: assets/fonts/NotoSansDevanagari-Bold.ttf
          weight: 700
    - family: Mukta
      fonts:
        - asset: assets/fonts/Mukta-Regular.ttf
        - asset: assets/fonts/Mukta-Medium.ttf
          weight: 500
```

### 4.4 Environment File (`.env.example` — committed; `.env` — gitignored)

```env
GOOGLE_MLKIT_API_KEY=
APP_ENV=dev
API_TIMEOUT_SECONDS=20
```

---

## 5. Architectural Decision Records (ADRs)

### ADR-01 — Clean Architecture with Feature-First Modularity
**Decision:** Combine a 3-layer Clean Architecture (`data` / `domain` / `presentation`) with **feature-first vertical slices** (`features/<name>/...`) plus shared app-level layers.
**Why:**
- The app will grow to many features (scanner, analysis engine, history, alternatives, auth). Vertical slices keep each feature self-contained so teams can work in parallel with minimal merge conflicts.
- The 3-layer split guarantees `domain` stays pure Dart — the analysis engine (ingredient parsing, additive risk scoring) becomes **unit-testable without any Flutter device**, which is critical for correctness in the health domain.
- Adding a feature = adding a folder. Deleting a feature = deleting a folder. No ripple effects.

### ADR-02 — Riverpod over Provider / Bloc
**Decision:** `flutter_riverpod` with `riverpod_generator` for compile-time-safe providers.
**Why:**
- **Testability:** providers are overridden trivially in tests — essential for mocking Dio/Hive/Firebase during widget tests.
- **Safety:** Riverpod throws on mis-use (e.g., reading a provider during build) instead of silently corrupting state.
- **Scalability:** code-gen providers eliminate manual `ChangeNotifier` boilerplate; each feature exposes only the providers it needs.
- **Scoped lifecycle:** `ProviderScope` and auto-dispose patterns fit camera/OCR resources that must be released.

### ADR-03 — GoRouter over Navigator 2.0 / auto_route
**Decision:** GoRouter for all navigation, declared centrally in `app/routes/app_router.dart`.
**Why:**
- **Declarative routing** keeps the full navigation graph in one file — easier to audit for scale than imperative `Navigator.push` scattered across screens.
- **Deep linking / Android App Links** become a low-effort add (QR codes on packaging pointing into the product screen).
- **Shell routes** natively support the bottom-nav shell (Home / Scan / History / Settings) with correct state preservation.
- **Guards** (e.g., region-lock to India, auth gate) can be applied at route level without touching screens.

### ADR-04 — Dio over http package
**Decision:** Dio as the only HTTP client, wrapped in `core/network/dio_client.dart`.
**Why:**
- **Interceptors** centralize logging, auth-token injection, and error normalization → `Failure` mapping in one place. At scale, adding retry/backoff or a cache-first interceptor is a one-file change.
- **Cancellation tokens** let an abandoned scan/product fetch free resources — critical on low-end Android devices.
- **Timeouts & connectivity hooks** (`connectivity_plus`) enable the offline-first cache fallback for poor-network Indian regions.

### ADR-05 — Freezed + json_serializable for all models
**Decision:** Every DTO, entity, and shared model is `@freezed` + `@JsonSerializable`, generated via `build_runner`.
**Why:**
- **Immutability** prevents accidental mutation of analyzed product/ingredient data — a correctness requirement for a health app.
- `copyWith` reduces boilerplate when updating cached scan records.
- **Union/sealed types** (e.g., `Failure` hierarchy, `ScanStatus = scanning|success|noBarcode|ocrFailed`) map perfectly to Freezed sealed classes, eliminating invalid states at compile time.
- Version-tolerant JSON parsing protects the app when backend/cloud schemas evolve.

### ADR-06 — flutter_dotenv for secrets
**Decision:** All non-code secrets (Google Cloud / Firebase keys, ML Kit key) live in `.env`, loaded once in `main()` before `runApp`.
**Why:**
- **12-factor config:** same build, different environments (dev/staging/prod) via one file swap.
- Firebase SDKs require initialization **before** the widget tree — dotenv ensures config is available synchronously at startup.
- `.env` is gitignored; `.env.example` documents required keys for onboarding.

### ADR-07 — Hive over shared_preferences / sqflite / Drift
**Decision:** Hive (pure-Dart) for local cache and offline scan history.
**Why:**
- **Speed:** Hive is an in-memory-map-backed store — product-cache lookups on repeated barcode scans are near-instant, improving UX on low-end devices.
- **Pure Dart** (no native plugin beyond path provider) → fewer Android build failures and smaller APK than SQLite-based options.
- **Box-per-domain** (`products`, `scans`, `settings`) with generated TypeAdapters pairs perfectly with the repository pattern — datasources swap Hive for a remote backend transparently.
- TTL eviction logic lives in `services/cache/hive_service.dart` so stale product data self-cleans.
- *Trade-off acknowledged:* Hive lacks SQL queries; we accept this because lookups are keyed by barcode/ID, not relational.

### ADR-08 — mobile_scanner for barcode capture
**Decision:** `mobile_scanner` (ML Kit-backed, CameraX under the hood) rather than `barcode_scan` or manual camera.
**Why:**
- **Android-first:** first-class CameraX integration → reliable auto-focus and resolution selection on the fragmented Android camera landscape in India.
- **Recyclable view** keeps the scanner alive across widget rebuilds without re-acquiring the camera — a major battery/smoothness win.
- Continuous (non-triggered) decode mode supports the "point at pack" UX; returns EAN-13, which we validate with a checksum utility in `core/utils/validators.dart`.

### ADR-09 — Google ML Kit OCR (on-device) for ingredient lists
**Decision:** `google_mlkit_text_recognition` to extract ingredient text from the "back-of-pack" Nutrition Facts panel.
**Why:**
- **On-device** = no image upload → privacy & offline capability (critical for users with poor connectivity).
- Chinese/Devanagari-friendly scripts supported by ML Kit — many Indian products have bilingual labels (English + Hindi/Marathi).
- Service wrapper (`services/mlkit/mlkit_ocr_service.dart`) owns the `TextRecognizer` lifecycle, releasing native resources after each scan to prevent memory leaks on low-RAM devices.

### ADR-10 — Backend: Firebase-ready, Supabase removed
**Decision:** Supabase has been completely removed — dependency, service wrapper, auth feature, env keys, and configuration. The project is prepared for Firebase: `firebase_core` remains for Crashlytics/Analytics, while Firestore/Auth integration is deferred until v2.
**Why:**
- The backend contract lives solely in `domain/repositories` (ProductRepository, ScanHistoryRepository, AdditiveRepository) — any backend (Firebase Firestore, plain REST, Open Food Facts) plugs into `data/datasources/remote/` without touching domain or UI.
- When Firebase Auth/Firestore are added, they follow the same vendor pattern as every SDK: init in `main()`, wrap in `services/<vendor>/`, expose via Riverpod — no architecture change required.

### ADR-11 — Firebase Crashlytics + Analytics
**Decision:** Crashlytics for crash/non-fatal reporting; Analytics for product metrics.
**Why:**
- Crashlytics captures `FlutterError.onError` + native Android crashes; paired with `services/crashlytics` wrapper it can enrich reports with barcode/scan context.
- Analytics events (`scan_completed`, `additive_viewed`, `product_not_found`) are typed constants in the service wrapper — keeping event names out of feature code prevents drift at scale.
- Both are **fire-and-forget** — failures to log never block UI; wrappers swallow errors.

### ADR-12 — Material 3 + centralized theme tokens
**Decision:** Material 3 (dynamic color optional, seeded brand token default) with tokens in `theme/`.
**Why:**
- M3 is Flutter's current design language and Google Play surfaces it as best practice for new Android apps.
- **Token separation** (`colors`, `typography`, `spacing`, `shadows`) means dark mode and accessibility (min contrast 4.5:1 for additive risk labels) are config-driven, not hacked per-screen.
- Devanagari-capable font stack (`Noto Sans Devanagari` + `Mukta`) is wired at the theme level so Hindi localization drops in without per-widget changes.

### ADR-13 — Android-first with minSdk 23
**Decision:** Android is the launch platform; minSdk 23 (Android 6.0) covers >95% of active Indian Android devices.
**Why:**
- India's Android user base skews heavily toward budget/lower-OS devices; minSdk 23 balances ML Kit/CameraX feature availability against reach.
- iOS folder remains scaffolded but non-priority; all code stays platform-agnostic so iOS is a config-only later effort.

### ADR-14 — Result/Either pattern for error handling
**Decision:** `core/utils/result.dart` defines `Result<E, T>` (Success/Failure) used by all use cases and repositories.
**Why:**
- Domain use cases return `Result<Product>` (single-generic, error side always an `AppFailure` subtype) instead of throwing — forces UI to handle failures explicitly (offline, not-found, parse error) and enables clean retry UI.
- Maps naturally to the sealed `AppFailure` hierarchy (Network, Server, Cache, Validation) → one `AppErrorRetry` widget handles every failure path.

### ADR-15 — Service wrappers isolate vendor SDKs
**Decision:** Every vendor SDK (ML Kit, Firebase, Hive) is touched only through its `services/<vendor>/` wrapper.
**Why:**
- Replacing Firebase Analytics with another tool, or Hive with Drift, becomes a single-file change.
- Wrappers centralize init-order in `main()`: `dotenv → Hive → Firebase → Crashlytics/ML Kit → runApp`.
- Feature code never imports vendor packages directly — keeps IDE suggestions clean and compile-time coupling low.

---

## 6. Minimum Android Configuration Notes

```kotlin
// android/app/build.gradle.kts (essentials)
android {
    defaultConfig {
        minSdk = 23
        targetSdk = 34
    }
}
dependencies {
    // ML Kit is bundled via the Flutter plugin — no manual Gradle dependency needed
}
```

- `AndroidManifest.xml` requires:
  ```xml
  <uses-permission android:name="android.permission.CAMERA" />
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-feature android:name="android.hardware.camera" android:required="true" />
  ```
- `google-services.json` (from Firebase console) goes into `android/app/`.
- ML Kit model download is automatic on first OCR use.

---

## 7. Planned Feature Roadmap (folders ready, code pending)

| Phase | Feature | Folder |
|-------|---------|--------|
| 1 | Barcode scanner + OCR capture | `features/scanner/` |
| 1 | Product lookup & ingredient analysis report | `features/product_detail/` |
| 1 | Offline-first cache + scan history | `features/history/` + `services/cache/` |
| 2 | Healthier alternatives engine | `features/product_detail/` (domain/use-cases) |
| 2 | Hindi localization (Devanagari fonts ready) | `shared/enums/` + `theme/` |
| 3 | Firebase Auth + cloud sync of scan history | `features/auth/` + `services/firebase/` |

---

*Generated as the architectural foundation for Scout Analysis. UI and screens intentionally excluded per project brief.*