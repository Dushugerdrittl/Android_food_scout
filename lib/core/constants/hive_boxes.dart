/// Centralised Hive box names. Referenced by service wrappers and
/// datasources so a rename is a single-file change.
abstract final class HiveBoxes {
  static const String products = 'products';
  static const String scans = 'scans';
  static const String favorites = 'favorites';
  static const String settings = 'settings';
  static const String userChoices = 'user_choices';
}

/// Keys used inside the Hive settings box.
///
/// Onboarding completion is persisted here to restore the previous tab for
/// users with an authorized account or an explicitly chosen guest session.
abstract final class SettingsKeys {
  /// `true` once the user has completed onboarding.
  static const String onboardingCompleted = 'onboarding_completed';

  /// `true` only after the user explicitly chooses to continue as a guest.
  static const String explicitGuestSession = 'explicit_guest_session';

  /// Index of the last active bottom-navigation tab (0=Home, 1=Scan,
  /// 2=History, 3=Profile) so the app reopens on the tab the user left.
  static const String lastTabIndex = 'last_tab_index';

  /// Selected appearance mode: `system`, `light`, or `dark`.
  static const String themeMode = 'theme_mode';
}
