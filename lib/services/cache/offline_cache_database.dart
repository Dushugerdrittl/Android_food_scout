import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/hive_boxes.dart';

/// Owns the app's Hive boxes — the offline cache.
///
/// Single owner of local persistence (vendor-wrapper rule, ADR-15): feature
/// and data code never call `Hive.initFlutter`/`Hive.openBox` directly.
/// Production uses the shared [instance]; tests construct their own with an
/// injectable `hiveInit` (e.g. `Hive.init(tempDir)`) so no plugins are needed.
///
/// Initialized during splash bootstrap. [initialize] is idempotent (safe for
/// hot restarts, where bootstrap re-runs while earlier Hive state survives),
/// and failures are non-fatal: the app falls back to memory-only behavior
/// when Hive is unavailable.
class OfflineCacheDatabase {
  OfflineCacheDatabase({Future<void> Function()? hiveInit})
      : _hiveInit = hiveInit ?? Hive.initFlutter;

  /// Shared production instance.
  static final OfflineCacheDatabase instance = OfflineCacheDatabase();

  final Future<void> Function() _hiveInit;

  bool _initialized = false;
  late final Box _products;
  late final Box _scans;
  late final Box _settings;

  /// Whether [initialize] has completed on this isolate.
  bool get isInitialized => _initialized;

  /// Products box — EAN-13 → `CachedProduct` JSON map.
  Box get products => _products;

  /// Scans box — scan key → `ScanHistory` JSON map + sync flag.
  Box get scans => _scans;

  /// Settings box — key → JSON map.
  Box get settings => _settings;

  /// Opens every declared box exactly once.
  Future<void> initialize() async {
    if (_initialized) return;
    await _hiveInit();
    final opened = await Future.wait([
      Hive.openBox(HiveBoxes.products),
      Hive.openBox(HiveBoxes.scans),
      Hive.openBox(HiveBoxes.settings),
    ]);
    _products = opened[0];
    _scans = opened[1];
    _settings = opened[2];
    _initialized = true;
  }
}
