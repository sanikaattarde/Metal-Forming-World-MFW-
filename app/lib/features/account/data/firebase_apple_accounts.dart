import 'package:firebase_auth/firebase_auth.dart';

import '../domain/apple_accounts.dart';
import '../domain/identity_provider.dart';

/// [AppleAccounts] through Firebase Authentication's own Apple flow on iOS
/// (`AppleAuthProvider`, no other package; CHG-06). Thin on purpose: it
/// runs only on a device or simulator.
///
/// It needs, all in MFW's accounts: the Sign in with Apple capability for
/// the app's bundle ID in MFW's Apple Developer account, the
/// `com.apple.developer.applesignin` entitlement in the signed build, and
/// the Apple provider turned on in Firebase. Until then the app does not
/// build this source (`AppleSignInSettings`).
final class FirebaseAppleAccounts implements AppleAccounts {
  /// Creates the source over [auth].
  const FirebaseAppleAccounts(this._auth);

  final FirebaseAuth _auth;

  // The address and the name, which Apple shares on the first sign-in only.
  static AppleAuthProvider _provider() => AppleAuthProvider()
    ..addScope('email')
    ..addScope('name');

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw IdentityError(codeFor(error.code));
    }
  }

  /// The port's code for the plugin's [code]: Apple's own sheet errors
  /// (`ASAuthorizationError`) as the plugin names them, and Firebase's codes
  /// unchanged.
  static String codeFor(String code) => switch (code) {
    'canceled' || 'web-context-canceled' => AppleAccounts.cancelled,
    'invalid-response' || 'not-handled' || 'failed' => AppleAccounts.failed,
    'operation-not-allowed' => AppleAccounts.notConfigured,
    _ => code,
  };

  @override
  Future<String?> signIn() => _guard(() async {
    final UserCredential credential = await _auth.signInWithProvider(
      _provider(),
    );
    return credential.additionalUserInfo?.authorizationCode;
  });

  @override
  Future<String?> reauthenticate() => _guard(() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const IdentityError('no-current-user');
    }
    final UserCredential credential = await user.reauthenticateWithProvider(
      _provider(),
    );
    return credential.additionalUserInfo?.authorizationCode;
  });

  @override
  Future<void> revoke(String authorizationCode) =>
      _guard(() => _auth.revokeTokenWithAuthorizationCode(authorizationCode));
}
