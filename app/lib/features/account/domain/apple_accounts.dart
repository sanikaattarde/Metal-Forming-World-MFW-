/// Sign in with Apple, iOS only (CHG-06: extra scope beyond the Statement
/// of Work, offered because App Store guideline 4.8 asks for it next to
/// Google Sign-In; R9, OQ-06). A port, so the account logic is tested with
/// a fake and the plugin stays in one thin adapter.
///
/// Unlike Google, Apple's sheet and the identity provider's sign-in are one
/// step on iOS, so a source signs in through the provider itself; the
/// account then shows through `IdentityProvider.userChanges`.
///
/// Every method throws `IdentityError` on a refusal or failure: [cancelled]
/// when the reader backs out of Apple's sheet, [notConfigured] when this
/// build cannot use Apple (no capability in MFW's Apple Developer account,
/// or no Apple provider in Firebase), [failed] for any other Apple error,
/// or the provider's own code.
abstract interface class AppleAccounts {
  /// Signs the reader in with the Apple ID they confirm. The address may be
  /// Apple's private relay (`@privaterelay.appleid.com`); it is accepted and
  /// kept as the account's address. Returns Apple's authorization code, or
  /// null when Apple gives none (the emulators).
  Future<String?> signIn();

  /// Confirms the signed-in Apple account with Apple again. Returns a fresh
  /// authorization code for [revoke], or null when Apple gives none.
  Future<String?> reauthenticate();

  /// Revokes the app's Apple tokens with [authorizationCode], as Apple
  /// requires when an account is deleted.
  Future<void> revoke(String authorizationCode);

  /// The reader backed out of Apple's sheet.
  static const String cancelled = 'apple-cancelled';

  /// Sign in with Apple is not set up for this build.
  static const String notConfigured = 'apple-not-configured';

  /// Apple's sheet failed for another reason.
  static const String failed = 'apple-failed';
}
