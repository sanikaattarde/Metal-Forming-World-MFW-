// MOD03-P3-T02: Google Sign-In in AccountAuthService, on SCR-A-01, SCR-A-02
// and SCR-A-08, with the account joining of the linking spike
// (MOD03-P3-T01, G21) and the emulator's test account (FR-AUTH-005,
// INT-AUTH-002; PROVISIONAL, DEC-006, C-04). Synthetic values only.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/app/theme/mfw_theme.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/config/google_sign_in_settings.dart';
import 'package:mfw_app/features/account/account.dart';

import 'fake_identity_provider.dart';

/// Google accounts held in memory: the next choice, or a failure code.
final class FakeGoogleAccounts implements GoogleAccounts {
  EmulatorGoogleAccount? next;
  String? failNext;
  int signOuts = 0;

  /// While set, a choice waits for it, to show the button busy.
  Completer<void>? hold;

  @override
  Future<String> pickIdToken() async {
    final Completer<void>? waiting = hold;
    if (waiting != null) {
      await waiting.future;
    }
    final String? code = failNext;
    if (code != null) {
      failNext = null;
      throw IdentityError(code);
    }
    final EmulatorGoogleAccount? account = next;
    if (account == null) {
      throw const IdentityError(GoogleAccounts.cancelled);
    }
    return EmulatorGoogleAccounts.tokenFor(account);
  }

  @override
  Future<void> signOut() async => signOuts++;
}

const EmulatorGoogleAccount verifiedReader = EmulatorGoogleAccount(
  email: 'reader@example.test',
  verified: true,
);

Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(MaterialApp(theme: buildMfwTheme(), home: screen));
  await tester.pump();
}

Finder get googleButton =>
    find.widgetWithText(OutlinedButton, AccountText.continueWithGoogle);

void main() {
  late FakeIdentityProvider identity;
  late FakeGoogleAccounts google;
  late AccountAuthService auth;

  setUp(() {
    identity = FakeIdentityProvider();
    google = FakeGoogleAccounts();
    auth = AccountAuthService(identity, google: google);
  });

  FailureCode? codeOf(Result<void> result) =>
      result is Err<void> ? result.failure.code : null;

  group('signInWithGoogle [FR-AUTH-005, OQ-04]', () {
    test(
      'without a Google source it is unavailable, and not offered',
      () async {
        final AccountAuthService none = AccountAuthService(identity);
        expect(none.googleAvailable, isFalse);
        expect(auth.googleAvailable, isTrue);
        expect(
          codeOf(await none.signInWithGoogle()),
          FailureCode.serviceUnavailable,
        );
        expect(identity.calls, isEmpty);
      },
    );

    test('a new Google reader with a verified address goes on to the '
        'profile (OQ-03)', () async {
      google.next = verifiedReader;
      expect(await auth.signInWithGoogle(), isA<Ok<void>>());
      final IdentityUser user = identity.currentUser!;
      expect(user.method, SignInMethod.google);
      expect(user.emailVerified, isTrue);
      expect(
        await auth.watchAccessState().first,
        AccessState.profileIncomplete,
      );
    });

    test('an address Google has not verified goes to the verify step '
        '(G21 E, OQ-04)', () async {
      google.next = const EmulatorGoogleAccount(
        email: 'new@example.test',
        verified: false,
      );
      expect(await auth.signInWithGoogle(), isA<Ok<void>>());
      expect(await auth.watchAccessState().first, AccessState.emailUnverified);
    });

    test(
      'a verified password account is joined, not duplicated (G21 A)',
      () async {
        final FakeIdentityAccount account = identity.addAccount(
          'reader@example.test',
          'right-password',
          verified: true,
        );
        google.next = verifiedReader;
        expect(await auth.signInWithGoogle(), isA<Ok<void>>());
        expect(identity.currentUser!.uid, account.uid);
        expect(identity.accounts, hasLength(1));
        // Both ways still work.
        await auth.signOut();
        expect(
          await auth.signInWithEmail(
            email: 'reader@example.test',
            password: 'right-password',
          ),
          isA<Ok<void>>(),
        );
      },
    );

    test('an unverified password account is taken over by Google, and its '
        'password stops (G21 B)', () async {
      final FakeIdentityAccount account = identity.addAccount(
        'reader@example.test',
        'old-password',
      );
      google.next = verifiedReader;
      expect(await auth.signInWithGoogle(), isA<Ok<void>>());
      expect(identity.currentUser!.uid, account.uid);
      await auth.signOut();
      expect(
        codeOf(
          await auth.signInWithEmail(
            email: 'reader@example.test',
            password: 'old-password',
          ),
        ),
        FailureCode.unauthenticated,
      );
    });

    test('a password sign-up with a Google address is refused as in use '
        '(G21 C)', () async {
      google.next = verifiedReader;
      await auth.signInWithGoogle();
      await auth.signOut();
      expect(
        codeOf(
          await auth.registerWithEmail(
            email: 'reader@example.test',
            password: 'a-new-password',
          ),
        ),
        FailureCode.conflict,
      );
    });

    test(
      'backing out of the choice is cancelled and signs nobody in',
      () async {
        expect(codeOf(await auth.signInWithGoogle()), FailureCode.cancelled);
        expect(identity.currentUser, isNull);
        expect(identity.calls, isEmpty);
      },
    );

    test('a client that is not set up is unavailable, with no retry', () async {
      google.failNext = GoogleAccounts.notConfigured;
      final Result<void> result = await auth.signInWithGoogle();
      expect(codeOf(result), FailureCode.serviceUnavailable);
      expect((result as Err<void>).failure.retryable, isFalse);
    });

    test('a failure keeps no token or address', () async {
      google.failNext = GoogleAccounts.failed;
      final Result<void> result = await auth.signInWithGoogle();
      expect(result, isA<Err<void>>());
      expect((result as Err<void>).failure.detail, isNot(contains('@')));
    });

    test('signing out also forgets the Google account on the device', () async {
      google.next = verifiedReader;
      await auth.signInWithGoogle();
      await auth.signOut();
      expect(identity.currentUser, isNull);
      expect(google.signOuts, 1);
    });
  });

  group('reauthenticateWithGoogle [FR-AUTH-009]', () {
    test('the same Google account confirms', () async {
      google.next = verifiedReader;
      await auth.signInWithGoogle();
      expect(await auth.reauthenticateWithGoogle(), isA<Ok<void>>());
    });

    test('another Google account is refused', () async {
      google.next = verifiedReader;
      await auth.signInWithGoogle();
      google.next = const EmulatorGoogleAccount(
        email: 'other@example.test',
        verified: true,
      );
      expect(
        codeOf(await auth.reauthenticateWithGoogle()),
        FailureCode.unauthenticated,
      );
    });

    test('a password session cannot confirm with Google', () async {
      identity.addAccount('reader@example.test', 'pw-123456', verified: true);
      await auth.signInWithEmail(
        email: 'reader@example.test',
        password: 'pw-123456',
      );
      google.next = verifiedReader;
      expect(
        codeOf(await auth.reauthenticateWithGoogle()),
        FailureCode.unauthenticated,
      );
    });
  });

  group('the emulator test account (ENV-LOCAL)', () {
    test('the token names the address and Google\'s verified flag', () {
      final Map<String, Object?> token = jsonDecode(
        EmulatorGoogleAccounts.tokenFor(
          const EmulatorGoogleAccount(
            email: ' Reader@Example.test ',
            verified: false,
          ),
        ),
      ) as Map<String, Object?>;
      expect(token, <String, Object?>{
        'sub': 'google-reader@example.test',
        'email': 'Reader@Example.test',
        'email_verified': false,
      });
    });

    test('cancelling the dialog is cancelled', () async {
      final EmulatorGoogleAccounts accounts = EmulatorGoogleAccounts(
        () async => null,
      );
      await expectLater(
        accounts.pickIdToken(),
        throwsA(
          isA<IdentityError>().having(
            (IdentityError e) => e.code,
            'code',
            GoogleAccounts.cancelled,
          ),
        ),
      );
    });
  });

  group('GoogleSignInSettings (CFG-09)', () {
    test('unset or replace-me counts as not set, per platform', () {
      final GoogleSignInSettings none = GoogleSignInSettings.fromDefines(
        const <String, String>{
          GoogleSignInSettings.iosClientIdKey: 'replace-me',
          GoogleSignInSettings.webClientIdKey: ' ',
        },
      );
      expect(none.isSetFor(android: true), isFalse);
      expect(none.isSetFor(android: false), isFalse);

      final GoogleSignInSettings ios = GoogleSignInSettings.fromDefines(
        const <String, String>{
          GoogleSignInSettings.iosClientIdKey: 'ios-client',
        },
      );
      expect(ios.isSetFor(android: false), isTrue);
      expect(ios.isSetFor(android: true), isFalse);
    });
  });

  group('the screens', () {
    testWidgets('SCR-A-01 offers Google only when asked to', (
      WidgetTester tester,
    ) async {
      await pumpScreen(
        tester,
        SignInScreen(auth: auth, onRegister: () {}, onForgotPassword: () {}),
      );
      expect(googleButton, findsNothing);

      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showGoogle: true,
        ),
      );
      expect(googleButton, findsOneWidget);
    });

    testWidgets('SCR-A-01: Continue with Google signs in, and backing out '
        'shows nothing', (WidgetTester tester) async {
      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showGoogle: true,
        ),
      );
      await tester.tap(googleButton);
      await tester.pumpAndSettle();
      expect(identity.currentUser, isNull);
      expect(find.byType(AccountNotice), findsNothing);

      google.next = verifiedReader;
      await tester.tap(googleButton);
      await tester.pumpAndSettle();
      expect(identity.currentUser?.method, SignInMethod.google);
    });

    testWidgets('SCR-A-01: a client that is not set up says so', (
      WidgetTester tester,
    ) async {
      google.failNext = GoogleAccounts.notConfigured;
      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showGoogle: true,
        ),
      );
      await tester.tap(googleButton);
      await tester.pumpAndSettle();
      expect(find.text(AccountText.googleUnavailable), findsOneWidget);
    });

    testWidgets('SCR-A-01: the button is busy while Google runs', (
      WidgetTester tester,
    ) async {
      google
        ..next = verifiedReader
        ..hold = Completer<void>();
      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showGoogle: true,
        ),
      );
      await tester.tap(googleButton);
      await tester.pump();
      expect(find.bySemanticsLabel('Working'), findsOneWidget);
      google.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Working'), findsNothing);
    });

    testWidgets('SCR-A-02 offers Google, and a taken address names both ways '
        '(G21 C)', (WidgetTester tester) async {
      identity.addAccount('reader@example.test', 'pw-123456');
      await pumpScreen(
        tester,
        RegisterScreen(auth: auth, onSignIn: () {}, showGoogle: true),
      );
      expect(googleButton, findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, AccountText.email),
        'reader@example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AccountText.password),
        'another-password',
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.tap(
        find.widgetWithText(FilledButton, AccountText.registerButton),
      );
      await tester.pumpAndSettle();
      expect(find.text(AccountText.addressInUse), findsOneWidget);
      expect(AccountText.addressInUse, contains('Continue with Google'));
    });

    testWidgets('SCR-A-08: a Google account confirms with Google, with no '
        'password field', (WidgetTester tester) async {
      google.next = verifiedReader;
      await auth.signInWithGoogle();
      int confirms = 0;
      final _RecentSignInAuth recent = _RecentSignInAuth(auth, () {
        confirms++;
      });
      await pumpScreen(
        tester,
        DeleteAccountScreen(
          auth: recent,
          onKeep: () {},
          sessionMethod: SignInMethod.google,
        ),
      );
      await tester.tap(
        find.widgetWithText(OutlinedButton, AccountText.deleteMyAccount),
      );
      await tester.pumpAndSettle();
      expect(find.text(AccountText.reauthGoogleNeeded), findsOneWidget);
      expect(
        find.widgetWithText(TextField, AccountText.password),
        findsNothing,
      );
      await tester.tap(
        find.widgetWithText(
          OutlinedButton,
          AccountText.confirmWithGoogleAndDelete,
        ),
      );
      await tester.pumpAndSettle();
      expect(confirms, 1);
      expect(recent.deleted, isTrue);
    });
  });
}

/// An [AuthService] whose deletion asks for a recent sign-in until the
/// reader confirms with Google, over the real service for everything else.
final class _RecentSignInAuth implements AuthService {
  _RecentSignInAuth(this._inner, this._onConfirm);

  final AccountAuthService _inner;
  final VoidCallback _onConfirm;
  bool _recent = false;
  bool deleted = false;

  @override
  Future<Result<void>> reauthenticateWithGoogle() async {
    final Result<void> result = await _inner.reauthenticateWithGoogle();
    if (result is Ok<void>) {
      _recent = true;
      _onConfirm();
    }
    return result;
  }

  @override
  Future<Result<void>> deleteAccount() async {
    if (!_recent) {
      return const Err<void>(AppFailure(FailureCode.unauthenticated));
    }
    deleted = true;
    return const Ok<void>(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
