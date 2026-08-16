/// Verification status of ingredient data.
enum VerificationStatus {
  /// Data has been verified.
  verified,

  /// Data is pending verification.
  pending,

  /// Data was rejected during verification.
  rejected,

  /// Unknown verification status.
  unknown,
}