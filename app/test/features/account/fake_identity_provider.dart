import 'dart:async';
import 'dart:convert';

import 'package:mfw_app/contracts/auth.dart';
import 'package:mfw_app/features/account/account.dart';

/// One account at the fake provider. Synthetic values only (DEC-024).
final class FakeIdentityAccount {
  FakeIdentityAccount({
    required this.uid,
    required this.email,
    required this.password,
  });

  final String uid;
  final String email;
  String password;
  bool verified = false;
  bool disabled = false;

  /// Whether the account can sign in with Google.
  bool google = false;

  /// The Apple ID's subject, once the account signs in with Apple.
  String? appleSubject;
}

/// A fake [IdentityProvider] that behaves like Firebase Authentication
/// without email-enumeration protection: an unknown address on a password
/// reset is reported, so the tests show that the service hides it.
///
/// Google sign-ins take the emulator's test token (an address and whether
/// Google verified it) and join accounts as the account-linking spike found
/// on the Auth emulator (MOD03-P3-T01, G21, cases A, B, E and F).
///
/// Apple sign-ins take the emulator's `apple.com` test token too, through
/// [signInWithAppleToken], which a fake Apple source calls as the real one
/// signs in through Firebase itself (CHG-06). An address the account
/// already uses with a password is refused, as Firebase does for a provider
/// it does not trust to own the address.
final class FakeIdentityProvider implements IdentityProvider {
  final Map<String, FakeIdentityAccount> accounts =
      <String, FakeIdentityAccount>{};
  final StreamController<IdentityUser?> _changes =
      StreamController<IdentityUser?>.broadcast(sync: true);
  FakeIdentityAccount? _signedIn;
  bool _sessionVerified = false;
  SignInMethod _method = SignInMethod.email;
  int _nextUid = 1;

  /// The provider code the next call fails with, once.
  String? failNext;

  /// While set, every call waits for it, to show a screen while busy.
  Completer<void>? hold;

  /// The calls made, by name, in order.
  final List<String> calls = <String>[];

  /// The addresses verification emails were sent to.
  final List<String> verificationEmails = <String>[];

  /// The addresses password resets were sent to.
  final List<String> passwordResets = <String>[];

  /// Adds an account, as if registered earlier.
  FakeIdentityAccount addAccount(
    String email,
    String password, {
    bool verified = false,
  }) {
    final FakeIdentityAccount account = FakeIdentityAccount(
      uid: 'uid-${_nextUid++}',
      email: email,
      password: password,
    )..verified = verified;
    accounts[email] = account;
    return account;
  }

  /// Opens the verification link, as the reader would in the email. The
  /// session sees it only after [reloadUser].
  void verifyByEmailLink(String email) => accounts[email]!.verified = true;

  IdentityUser? _user() {
    final FakeIdentityAccount? account = _signedIn;
    return account == null
        ? null
        : IdentityUser(
            uid: account.uid,
            email: account.email,
            emailVerified: _sessionVerified,
            method: _method,
          );
  }

  Future<void> _step(String name) async {
    calls.add(name);
    final Completer<void>? waiting = hold;
    if (waiting != null) {
      await waiting.future;
    }
    final String? code = failNext;
    if (code != null) {
      failNext = null;
      throw IdentityError(code);
    }
  }

  void _setSignedIn(
    FakeIdentityAccount? account, {
    SignInMethod method = SignInMethod.email,
  }) {
    _signedIn = account;
    _method = account == null ? SignInMethod.email : method;
    _sessionVerified = account?.verified ?? false;
    _changes.add(_user());
  }

  @override
  Stream<IdentityUser?> userChanges() async* {
    yield _user();
    yield* _changes.stream;
  }

  @override
  IdentityUser? get currentUser => _user();

  @override
  Future<void> createAccount({
    required String email,
    required String password,
  }) async {
    await _step('createAccount');
    if (accounts.containsKey(email)) {
      throw const IdentityError('email-already-in-use');
    }
    if (password.length < 6) {
      throw const IdentityError('weak-password');
    }
    _setSignedIn(addAccount(email, password));
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _step('signIn');
    final FakeIdentityAccount? account = accounts[email];
    if (account == null || account.password != password) {
      throw const IdentityError('invalid-credential');
    }
    if (account.disabled) {
      throw const IdentityError('user-disabled');
    }
    _setSignedIn(account);
  }

  @override
  Future<void> sendVerificationEmail() async {
    await _step('sendVerificationEmail');
    final FakeIdentityAccount? account = _signedIn;
    if (account == null) {
      throw const IdentityError('no-current-user');
    }
    verificationEmails.add(account.email);
  }

  @override
  Future<void> reloadUser() async {
    await _step('reloadUser');
    final FakeIdentityAccount? account = _signedIn;
    if (account == null) {
      throw const IdentityError('no-current-user');
    }
    _sessionVerified = account.verified;
    _changes.add(_user());
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _step('sendPasswordReset');
    if (!accounts.containsKey(email)) {
      throw const IdentityError('user-not-found');
    }
    passwordResets.add(email);
  }

  @override
  Future<void> reauthenticate(String password) async {
    await _step('reauthenticate');
    final FakeIdentityAccount? account = _signedIn;
    if (account == null) {
      throw const IdentityError('no-current-user');
    }
    if (account.password != password) {
      throw const IdentityError('invalid-credential');
    }
  }

  static ({String email, bool verified, String sub}) _readToken(
    String idToken,
  ) {
    final Object? json = jsonDecode(idToken);
    if (json is! Map<String, Object?> || json['email'] is! String) {
      throw const IdentityError('invalid-credential');
    }
    return (
      email: json['email']! as String,
      verified: json['email_verified'] == true,
      sub: (json['sub'] as String?) ?? '',
    );
  }

  /// Signs in with the emulator's `apple.com` [idToken]. The same subject
  /// is the same account, even when Apple relays the address.
  Future<void> signInWithAppleToken(String idToken) async {
    await _step('signInWithApple');
    final ({String email, bool verified, String sub}) token = _readToken(
      idToken,
    );
    FakeIdentityAccount? account;
    for (final FakeIdentityAccount each in accounts.values) {
      if (each.appleSubject == token.sub) {
        account = each;
      }
    }
    if (account == null) {
      final FakeIdentityAccount? sameAddress = accounts[token.email];
      if (sameAddress != null) {
        throw const IdentityError('account-exists-with-different-credential');
      }
      account = addAccount(token.email, '', verified: token.verified)
        ..appleSubject = token.sub;
    }
    if (account.disabled) {
      throw const IdentityError('user-disabled');
    }
    _setSignedIn(account, method: SignInMethod.apple);
  }

  /// Confirms the signed-in Apple account with [idToken]. Throws
  /// `user-mismatch` for another Apple ID.
  Future<void> reauthenticateWithAppleToken(String idToken) async {
    await _step('reauthenticateWithApple');
    final FakeIdentityAccount? account = _signedIn;
    if (account == null) {
      throw const IdentityError('no-current-user');
    }
    if (_readToken(idToken).sub != account.appleSubject) {
      throw const IdentityError('user-mismatch');
    }
  }

  @override
  Future<void> signInWithGoogle(String idToken) async {
    await _step('signInWithGoogle');
    final ({String email, bool verified, String sub}) token = _readToken(
      idToken,
    );
    final FakeIdentityAccount? existing = accounts[token.email];
    final FakeIdentityAccount account;
    if (existing == null) {
      // E and F: a new account, verified as Google says.
      account = addAccount(token.email, '', verified: token.verified);
    } else if (existing.verified) {
      // A: joined to the verified password account.
      account = existing;
    } else {
      // B: Google takes the unverified account over; its password stops.
      account = existing
        ..password = ''
        ..verified = token.verified;
    }
    if (account.disabled) {
      throw const IdentityError('user-disabled');
    }
    account.google = true;
    _setSignedIn(account, method: SignInMethod.google);
  }

  @override
  Future<void> reauthenticateWithGoogle(String idToken) async {
    await _step('reauthenticateWithGoogle');
    final FakeIdentityAccount? account = _signedIn;
    if (account == null) {
      throw const IdentityError('no-current-user');
    }
    if (_readToken(idToken).email != account.email) {
      throw const IdentityError('user-mismatch');
    }
  }

  @override
  Future<void> signOut() async {
    await _step('signOut');
    _setSignedIn(null);
  }
}
