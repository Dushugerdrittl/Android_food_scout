/// Authentication providers supported by the app.
///
/// `anonymous` and `email` require only Firebase Auth. `google` is
/// prepared (architecture wired) but not launched until OAuth scopes and
/// Play Services verification are configured.
enum AuthProvider {
  /// Signed in as a guest — no credentials, no data sync.
  anonymous,

  /// Email + password credential flow (architecture prepared).
  email,

  /// Google OAuth (architecture prepared, not yet enabled).
  google;

  /// Stable identifier used by analytics and stored profiles.
  String get label => switch (this) {
        AuthProvider.anonymous => 'anonymous',
        AuthProvider.email => 'email',
        AuthProvider.google => 'google',
      };
}