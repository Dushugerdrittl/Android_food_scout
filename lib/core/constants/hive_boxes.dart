/// Centralised Hive box names. Referenced by service wrappers and
/// datasources so a rename is a single-file change.
abstract final class HiveBoxes {
  static const String products = 'products';
  static const String scans = 'scans';
  static const String settings = 'settings';
}

/// Keys used inside the Hive settings box.
///
/// ADR — onboarding completion is persisted here so the splash screen can
/// skip the carousel/authentication flow on subsequent launches and hand off
/// directly to the app shell (the user's last state is preserved).
abstract final class SettingsKeys {
  /// `true` once the user has finished onboarding (signed in or skipped).
  static const String onboardingCompleted = 'onboarding_completed';

  /// Index of the last active bottom-navigation tab (0=Home, 1=Scan,
  /// 2=History, 3=Profile) so the app reopens on the tab the user left.
  static const String lastTabIndex = 'last_tab_index';
}