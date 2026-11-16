import 'dart:convert';

import '../domain/google_accounts.dart';
import '../domain/identity_provider.dart';

/// A test Google account for the local emulators: the address and whether
/// Google has verified it. Synthetic values only (DEC-024).
final class EmulatorGoogleAccount {
  /// Creates the account.
  const EmulatorGoogleAccount({required this.email, required this.verified});

  /// The address the test account uses.
  final String email;

  /// Whether Google reports the address as verified (OQ-04).
  final bool verified;
}

/// [GoogleAccounts] for ENV-LOCAL only: the Firebase Auth emulator accepts
/// an unsigned token that names the address and whether Google verified it,
/// as the account-linking spike did (MOD03-P3-T01, G21). No Google service
/// is called. The real service refuses such a token, so this source is
/// never built outside the emulators.
final class EmulatorGoogleAccounts implements GoogleAccounts {
  /// Creates the source. [ask] asks the developer for the test account, or
  /// returns null when the developer backs out.
  const EmulatorGoogleAccounts(this._ask);

  final Future<EmulatorGoogleAccount?> Function() _ask;

  /// The token the emulator accepts for [account]. The subject follows the
  /// address, so the same test address is the same Google account.
  static String tokenFor(EmulatorGoogleAccount account) =>
      jsonEncode(<String, Object>{
        'sub': 'google-${account.email.trim().toLowerCase()}',
        'email': account.email.trim(),
        'email_verified': account.verified,
      });

  @override
  Future<String> pickIdToken() async {
    final EmulatorGoogleAccount? account = await _ask();
    if (account == null) {
      throw const IdentityError(GoogleAccounts.cancelled);
    }
    return tokenFor(account);
  }

  @override
  Future<void> signOut() async {}
}
