// CHG-06: Sign in with Apple on iOS, beyond the Statement of Work, in
// AccountAuthService, on SCR-A-01, SCR-A-02 and SCR-A-08, with Apple's
// private relay addresses, the revocation before deletion, the build
// setting and the emulator's test Apple ID. Synthetic values only.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/app/theme/mfw_theme.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/config/apple_sign_in_settings.dart';
import 'package:mfw_app/features/account/account.dart';

import 'fake_identity_provider.dart';

/// Apple's sheet held in memory: the next Apple ID, or a failure code. It
/// signs in through the fake provider, as the real source signs in through
/// Firebase, and logs each step into [log].
final class FakeAppleAccounts implements AppleAccounts {
  FakeAppleAccounts(this._identity, this.log);

  final FakeIdentityProvider _identity;
  final List<String> log;

  EmulatorAppleAccount? next;
  String? failNext;
  String? failRevoke;

  /// The authorization code Apple gives, or null (the emulators).
  String? code = 'apple-code-1';

  /// While set, the sheet waits for it, to show the button busy.
  Completer<void>? hold;

  Future<String> _sheet() async {
    final Completer<void>? waiting = hold;
    if (waiting != null) {
      await waiting.future;
    }
    final String? failure = failNext;
    if (failure != null) {
      failNext = null;
      throw IdentityError(failure);
    }
    final EmulatorAppleAccount? account = next;
    if (account == null) {
      throw const IdentityError(AppleAccounts.cancelled);
    }
    return EmulatorAppleAccounts.tokenFor(account);
  }

  @override
  Future<String?> signIn() async {
    await _identity.signInWithAppleToken(await _sheet());
    log.add('apple signIn');
    return code;
  }

  @override
  Future<String?> reauthenticate() async {
    log.add('apple reauthenticate');
    await _identity.reauthenticateWithAppleToken(await _sheet());
    return code;
  }

  @override
  Future<void> revoke(String authorizationCode) async {
    final String? failure = failRevoke;
    if (failure != null) {
      throw IdentityError(failure);
    }
    log.add('apple revoke $authorizationCode');
  }
}

/// OP-12, logged into the same list as Apple's steps, so the order shows.
final class LoggingBackend implements BackendCalls {
  LoggingBackend(this.log);

  final List<String> log;

  @override
  Future<Map<String, Object?>> call(
    String operation,
    Map<String, Object?> data,
  ) async {
    log.add('backend $operation');
    return <String, Object?>{'state': 'deleted'};
  }
}

const EmulatorAppleAccount appleReader = EmulatorAppleAccount(
  email: 'apple-reader@example.test',
);

const EmulatorAppleAccount hiddenReader = EmulatorAppleAccount(
  email: 'hidden-reader@example.test',
  hideEmail: true,
);

Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(MaterialApp(theme: buildMfwTheme(), home: screen));
  await tester.pump();
}

Finder get appleButton =>
    find.byKey(const ValueKey<String>('continue-with-apple'));

Finder get googleButton =>
    find.byKey(const ValueKey<String>('continue-with-google'));

void main() {
  late FakeIdentityProvider identity;
  late List<String> log;
  late FakeAppleAccounts apple;
  late AccountAuthService auth;

  setUp(() {
    identity = FakeIdentityProvider();
    log = <String>[];
    apple = FakeAppleAccounts(identity, log);
    auth = AccountAuthService(
      identity,
      backend: LoggingBackend(log),
      apple: apple,
      requestIds: () => 'request-1',
    );
  });

  FailureCode? codeOf(Result<void> result) =>
      result is Err<void> ? result.failure.code : null;

  group('signInWithApple', () {
    test(
      'without an Apple source it is unavailable, and not offered',
      () async {
        final AccountAuthService none = AccountAuthService(identity);
        expect(none.appleAvailable, isFalse);
        expect(auth.appleAvailable, isTrue);
        expect(
          codeOf(await none.signInWithApple()),
          FailureCode.serviceUnavailable,
        );
      },
    );

    test('a new Apple reader goes on to the profile step (OQ-03)', () async {
      apple.next = appleReader;
      expect(await auth.signInWithApple(), isA<Ok<void>>());
      expect(identity.currentUser?.method, SignInMethod.apple);
      expect(identity.currentUser?.email, appleReader.email);
      expect(
        await auth.watchAccessState().first,
        AccessState.profileIncomplete,
      );
    });

    test('a hidden address is a relay address, kept as Apple gives it, and '
        'the same Apple ID is the same account', () async {
      apple.next = hiddenReader;
      expect(await auth.signInWithApple(), isA<Ok<void>>());
      final IdentityUser first = identity.currentUser!;
      expect(AccountRules.isAppleRelay(first.email), isTrue);
      expect(first.email, isNot(contains('hidden-reader@example.test')));
      expect(first.emailVerified, isTrue);

      await auth.signOut();
      expect(await auth.signInWithApple(), isA<Ok<void>>());
      expect(identity.currentUser!.uid, first.uid);
    });

    test('an address already used with a password is a conflict', () async {
      identity.addAccount(appleReader.email, 'pw-123456', verified: true);
      apple.next = appleReader;
      expect(codeOf(await auth.signInWithApple()), FailureCode.conflict);
      expect(identity.currentUser, isNull);
    });

    test('backing out of the sheet is cancelled', () async {
      expect(codeOf(await auth.signInWithApple()), FailureCode.cancelled);
    });

    test('Apple not set up is unavailable with no retry; another Apple '
        'failure can be retried', () async {
      apple
        ..next = appleReader
        ..failNext = AppleAccounts.notConfigured;
      final Result<void> notSetUp = await auth.signInWithApple();
      expect(codeOf(notSetUp), FailureCode.serviceUnavailable);
      expect((notSetUp as Err<void>).failure.retryable, isFalse);

      apple.failNext = AppleAccounts.failed;
      final Result<void> failed = await auth.signInWithApple();
      expect(codeOf(failed), FailureCode.serviceUnavailable);
      expect((failed as Err<void>).failure.retryable, isTrue);
    });
  });

  group('deleteAccount for an Apple account', () {
    setUp(() async {
      apple.next = appleReader;
      await auth.signInWithApple();
      log.clear();
    });

    test(
      'asks Apple again, revokes with the fresh code, then calls OP-12',
      () async {
        expect(await auth.deleteAccount(), isA<Ok<void>>());
        expect(log, <String>[
          'apple reauthenticate',
          'apple revoke apple-code-1',
          'backend requestAccountDeletion',
        ]);
        expect(identity.currentUser, isNull);
      },
    );

    test('backing out of the sheet deletes nothing', () async {
      apple.next = null;
      expect(codeOf(await auth.deleteAccount()), FailureCode.cancelled);
      expect(log, <String>['apple reauthenticate']);
      expect(identity.currentUser, isNotNull);
    });

    test('another Apple ID is refused, and nothing is deleted', () async {
      apple.next = const EmulatorAppleAccount(email: 'other@example.test');
      expect(codeOf(await auth.deleteAccount()), FailureCode.unauthenticated);
      expect(log, isNot(contains('backend requestAccountDeletion')));
    });

    test('a revocation that fails deletes nothing', () async {
      apple.failRevoke = 'network-request-failed';
      expect(codeOf(await auth.deleteAccount()), FailureCode.network);
      expect(log, <String>['apple reauthenticate']);
      expect(identity.currentUser, isNotNull);
    });

    test('with no code from Apple (the emulators) there is nothing to '
        'revoke, and the deletion goes on', () async {
      apple.code = null;
      expect(await auth.deleteAccount(), isA<Ok<void>>());
      expect(log, <String>[
        'apple reauthenticate',
        'backend requestAccountDeletion',
      ]);
    });

    test('a password account is not sent to Apple', () async {
      await auth.signOut();
      identity.addAccount('reader@example.test', 'pw-123456', verified: true);
      await auth.signInWithEmail(
        email: 'reader@example.test',
        password: 'pw-123456',
      );
      log.clear();
      expect(await auth.deleteAccount(), isA<Ok<void>>());
      expect(log, <String>['backend requestAccountDeletion']);
    });
  });

  group('the sources and settings', () {
    test('the emulator token: the subject follows the address, and Apple '
        'reports every address as verified', () {
      final Map<String, Object?> plain = jsonDecode(
        EmulatorAppleAccounts.tokenFor(appleReader),
      ) as Map<String, Object?>;
      expect(plain['email'], appleReader.email);
      expect(plain['email_verified'], isTrue);
      final Map<String, Object?> hidden = jsonDecode(
        EmulatorAppleAccounts.tokenFor(hiddenReader),
      ) as Map<String, Object?>;
      expect(hidden['sub'], 'apple-hidden-reader@example.test');
      expect(
        hidden['email'],
        'relay-hidden-reader-example-test@privaterelay.appleid.com',
      );
      expect(
        EmulatorAppleAccounts.addressFor(hiddenReader),
        EmulatorAppleAccounts.addressFor(hiddenReader),
      );
    });

    test('relay addresses are recognised, whatever the case', () {
      expect(AccountRules.isAppleRelay('abc@privaterelay.appleid.com'), isTrue);
      expect(AccountRules.isAppleRelay('ABC@PrivateRelay.AppleID.com'), isTrue);
      expect(AccountRules.isAppleRelay('reader@example.test'), isFalse);
      expect(AccountRules.isAppleRelay(null), isFalse);
    });

    test('the plugin\'s Apple codes map to the port\'s', () {
      expect(
        FirebaseAppleAccounts.codeFor('canceled'),
        AppleAccounts.cancelled,
      );
      expect(
        FirebaseAppleAccounts.codeFor('web-context-canceled'),
        AppleAccounts.cancelled,
      );
      for (final String code in <String>[
        'invalid-response',
        'not-handled',
        'failed',
      ]) {
        expect(FirebaseAppleAccounts.codeFor(code), AppleAccounts.failed);
      }
      expect(
        FirebaseAppleAccounts.codeFor('operation-not-allowed'),
        AppleAccounts.notConfigured,
      );
      expect(
        FirebaseAppleAccounts.codeFor('network-request-failed'),
        'network-request-failed',
      );
    });

    test('Apple, then Google, then email decides the session method', () {
      expect(
        FirebaseIdentityProvider.methodOf(<String>['password', 'apple.com']),
        SignInMethod.apple,
      );
      expect(
        FirebaseIdentityProvider.methodOf(<String>['password', 'google.com']),
        SignInMethod.google,
      );
      expect(
        FirebaseIdentityProvider.methodOf(<String>['password']),
        SignInMethod.email,
      );
    });

    test('only true turns the build setting on, and only on iOS', () {
      expect(
        AppleSignInSettings.fromDefines(const <String, String>{}).enabled,
        isFalse,
      );
      for (final String value in <String>['', 'replace-me', 'false', 'yes']) {
        expect(
          AppleSignInSettings.fromDefines(<String, String>{
            AppleSignInSettings.enabledKey: value,
          }).enabled,
          isFalse,
        );
      }
      final AppleSignInSettings on = AppleSignInSettings.fromDefines(
        const <String, String>{AppleSignInSettings.enabledKey: ' TRUE '},
      );
      expect(on.isOnFor(ios: true), isTrue);
      expect(on.isOnFor(ios: false), isFalse);
      expect(
        const AppleSignInSettings().isOnFor(ios: true),
        isFalse,
        reason: 'off in every build until CHG-06 and MFW\'s account',
      );
    });
  });

  group('the screens', () {
    testWidgets('SCR-A-01 with both: Google and Apple side by side, half the '
        'width each', (WidgetTester tester) async {
      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showGoogle: true,
          showApple: true,
        ),
      );
      expect(googleButton, findsOneWidget);
      expect(appleButton, findsOneWidget);
      final Rect google = tester.getRect(googleButton);
      final Rect appleRect = tester.getRect(appleButton);
      expect(google.top, appleRect.top);
      expect(google.width, appleRect.width);
      expect(google.right, lessThan(appleRect.left));
      expect(find.text(AccountText.continueWithApple), findsOneWidget);
      expect(find.text(AccountText.continueWithGoogle), findsOneWidget);
    });

    testWidgets('only Apple takes the whole width; neither shows no section', (
      WidgetTester tester,
    ) async {
      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showApple: true,
        ),
      );
      expect(googleButton, findsNothing);
      final double full = tester
          .getRect(find.widgetWithText(FilledButton, AccountText.signInButton))
          .width;
      expect(tester.getRect(appleButton).width, full);

      await pumpScreen(
        tester,
        SignInScreen(auth: auth, onRegister: () {}, onForgotPassword: () {}),
      );
      expect(appleButton, findsNothing);
      expect(find.text(AccountText.or), findsNothing);
    });

    testWidgets('a narrow phone at a large text size: the half-width labels '
        'scale down instead of overflowing', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildMfwTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 900),
              textScaler: TextScaler.linear(2),
            ),
            child: SignInScreen(
              auth: auth,
              onRegister: () {},
              onForgotPassword: () {},
              showGoogle: true,
              showApple: true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(appleButton, findsOneWidget);
    });

    testWidgets('Continue with Apple signs in, backing out shows nothing, and '
        'Apple not set up says so', (WidgetTester tester) async {
      await pumpScreen(
        tester,
        SignInScreen(
          auth: auth,
          onRegister: () {},
          onForgotPassword: () {},
          showGoogle: true,
          showApple: true,
        ),
      );
      await tester.tap(appleButton);
      await tester.pumpAndSettle();
      expect(find.byType(AccountNotice), findsNothing);
      expect(identity.currentUser, isNull);

      apple
        ..next = appleReader
        ..failNext = AppleAccounts.notConfigured;
      await tester.tap(appleButton);
      await tester.pumpAndSettle();
      expect(find.text(AccountText.appleUnavailable), findsOneWidget);

      await tester.tap(appleButton);
      await tester.pumpAndSettle();
      expect(identity.currentUser?.method, SignInMethod.apple);
      expect(find.byType(AccountNotice), findsNothing);
    });

    testWidgets('both buttons wait while Apple runs', (
      WidgetTester tester,
    ) async {
      apple
        ..next = appleReader
        ..hold = Completer<void>();
      await pumpScreen(
        tester,
        RegisterScreen(
          auth: auth,
          onSignIn: () {},
          showGoogle: true,
          showApple: true,
        ),
      );
      await tester.ensureVisible(appleButton);
      await tester.tap(appleButton);
      await tester.pump();
      expect(find.bySemanticsLabel('Working'), findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(googleButton).enabled, isFalse);
      expect(tester.widget<ButtonStyleButton>(appleButton).enabled, isFalse);
      apple.hold!.complete();
      await tester.pumpAndSettle();
      expect(identity.currentUser?.method, SignInMethod.apple);
    });

    testWidgets('SCR-A-08: an Apple account confirms with Apple from the '
        'start, with no password field', (WidgetTester tester) async {
      apple.next = appleReader;
      await auth.signInWithApple();
      log.clear();
      await pumpScreen(
        tester,
        DeleteAccountScreen(
          auth: auth,
          onKeep: () {},
          sessionMethod: SignInMethod.apple,
        ),
      );
      expect(
        find.widgetWithText(
          OutlinedButton,
          AccountText.confirmWithAppleAndDelete,
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextField, AccountText.password),
        findsNothing,
      );

      apple.next = null;
      await tester.tap(
        find.widgetWithText(
          OutlinedButton,
          AccountText.confirmWithAppleAndDelete,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AccountText.reauthAppleNeeded), findsOneWidget);
      expect(log, isNot(contains('backend requestAccountDeletion')));

      apple.next = appleReader;
      await tester.tap(
        find.widgetWithText(
          OutlinedButton,
          AccountText.confirmWithAppleAndDelete,
        ),
      );
      await tester.pumpAndSettle();
      expect(log, <String>[
        'apple reauthenticate',
        'apple reauthenticate',
        'apple revoke apple-code-1',
        'backend requestAccountDeletion',
      ]);
      expect(identity.currentUser, isNull);
    });
  });
}
