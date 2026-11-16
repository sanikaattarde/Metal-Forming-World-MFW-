import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';

import '../domain/account_rules.dart';
import '../domain/apple_accounts.dart';
import '../domain/identity_provider.dart';

/// A test Apple ID for the local emulators: the address, and whether the
/// reader asks Apple to hide it behind a private relay. Synthetic values
/// only (DEC-024).
final class EmulatorAppleAccount {
  /// Creates the account.
  const EmulatorAppleAccount({required this.email, this.hideEmail = false});

  /// The address of the test Apple ID.
  final String email;

  /// Whether Apple gives the app a private relay address instead.
  final bool hideEmail;
}

/// [AppleAccounts] for ENV-LOCAL only: the Firebase Auth emulator accepts
/// an unsigned `apple.com` token, as it does for Google (MOD03-P3-T01, G21).
/// No Apple service is called, so there is no authorization code and
/// nothing to revoke. The real service refuses such a token, so this
/// source is never built outside the emulators.
final class EmulatorAppleAccounts implements AppleAccounts {
  /// Creates the source over [auth]. [ask] asks the developer for the test
  /// Apple ID, or returns null when the developer backs out.
  const EmulatorAppleAccounts(this._auth, this._ask);

  final FirebaseAuth _auth;
  final Future<EmulatorAppleAccount?> Function() _ask;

  /// The address Apple gives the app for [account]: the address itself, or
  /// a private relay address that stays the same for the same Apple ID.
  static String addressFor(EmulatorAppleAccount account) {
    final String email = account.email.trim().toLowerCase();
    if (!account.hideEmail) {
      return account.email.trim();
    }
    final String local = email.replaceAll(RegExp('[^a-z0-9]+'), '-');
    return 'relay-$local@${AccountRules.appleRelayDomain}';
  }

  /// The token the emulator accepts for [account]. The subject follows the
  /// address, so the same test address is the same Apple ID. Apple always
  /// reports the address, relay or not, as verified.
  static String tokenFor(EmulatorAppleAccount account) =>
      jsonEncode(<String, Object>{
        'sub': 'apple-${account.email.trim().toLowerCase()}',
        'email': addressFor(account),
        'email_verified': true,
      });

  Future<OAuthCredential> _credential() async {
    final EmulatorAppleAccount? account = await _ask();
    if (account == null) {
      throw const IdentityError(AppleAccounts.cancelled);
    }
    return OAuthProvider('apple.com').credential(idToken: tokenFor(account));
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw IdentityError(error.code);
    }
  }

  @override
  Future<String?> signIn() => _guard(() async {
    await _auth.signInWithCredential(await _credential());
    return null;
  });

  @override
  Future<String?> reauthenticate() => _guard(() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const IdentityError('no-current-user');
    }
    await user.reauthenticateWithCredential(await _credential());
    return null;
  });

  @override
  Future<void> revoke(String authorizationCode) async {}
}
