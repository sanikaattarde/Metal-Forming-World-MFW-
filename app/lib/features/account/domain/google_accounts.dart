/// Where MOD-03 gets a Google ID token for Firebase Authentication
/// (MOD03-P3-T02; FR-AUTH-005, INT-AUTH-002). A port, so that the account
/// logic is tested with a fake, and so that the local emulators can use a
/// test account in place of Google (ENV-LOCAL only).
///
/// Google Sign-In is PROVISIONAL (DEC-006, C-04): MFW has not yet confirmed
/// the scope (OQ-29) or accepted the App Store guideline 4.8 risk (OQ-06).
abstract interface class GoogleAccounts {
  /// Lets the reader choose a Google account, and returns Google's ID token
  /// for it.
  ///
  /// Throws `IdentityError(GoogleAccounts.cancelled)` when the reader backs
  /// out, and `IdentityError` with another `google-` code on any other
  /// failure. The token is passed to the identity provider and never kept.
  Future<String> pickIdToken();

  /// Forgets the chosen Google account on this device, so that the next
  /// sign-in offers the choice again. Never throws.
  Future<void> signOut();

  /// The code for a choice the reader backed out of.
  static const String cancelled = 'google-cancelled';

  /// The code for a Google client that is not set up (CFG-09).
  static const String notConfigured = 'google-not-configured';

  /// The code for any other Google failure.
  static const String failed = 'google-failed';
}
