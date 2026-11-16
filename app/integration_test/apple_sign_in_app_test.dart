// CHG-06 through the whole app on an iPhone simulator against the local
// emulators: the real MfwApp, router and screens, with Sign in with Apple
// on the emulators' test Apple ID (ENV-LOCAL); and the deletion of an Apple
// account through OP-12. Synthetic values only (DEC-024).
//
// Run with the emulators started from `backend/` and `config/public` seeded,
// then, from `app/`:
//   flutter test integration_test/apple_sign_in_app_test.dart -d <id>
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mfw_app/app/app.dart';
import 'package:mfw_app/app/firebase_bootstrap.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/config/app_config.dart';
import 'package:mfw_app/core/config/firebase_settings.dart';
import 'package:mfw_app/features/account/account.dart';

/// Pumps frames until [finder] finds something, or fails after [seconds].
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int seconds = 30,
}) async {
  for (int i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('not found after $seconds s: $finder');
}

Finder get appleButton =>
    find.byKey(const ValueKey<String>('continue-with-apple'));

Finder get googleButton =>
    find.byKey(const ValueKey<String>('continue-with-google'));

Future<void> openSignIn(WidgetTester tester) async {
  await pumpUntilFound(tester, find.text('Settings'));
  await tester.tap(find.text('Settings').last);
  await pumpUntilFound(tester, find.text('Sign in or create an account'));
  await tester.tap(find.text('Sign in or create an account'));
  await pumpUntilFound(tester, appleButton);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseServices firebase;
  final String stamp = DateTime.now().millisecondsSinceEpoch.toString();

  setUpAll(() async {
    firebase = await startFirebase(FirebaseSettings.emulators());
  });

  Widget app() => ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(
        AppConfig.fromDefines(const <String, String>{}),
      ),
      firebaseServicesProvider.overrideWithValue(firebase),
    ],
    child: const MfwApp(),
  );

  testWidgets('on the emulators SCR-A-01 shows Google and Apple side by '
      'side, and the test Apple ID with a hidden address reaches the profile '
      'step', (WidgetTester tester) async {
    await FirebaseAuth.instance.signOut();
    await tester.pumpWidget(app());
    await openSignIn(tester);

    final Rect google = tester.getRect(googleButton);
    final Rect apple = tester.getRect(appleButton);
    expect(google.top, apple.top);
    expect(google.width, apple.width);

    await tester.tap(appleButton);
    await pumpUntilFound(tester, find.text(AccountText.emulatorAppleTitle));
    await tester.enterText(
      find.byType(TextField).last,
      'app-apple-$stamp@example.test',
    );
    await tester.tap(find.text(AccountText.emulatorAppleHideEmail));
    await tester.pump();
    await tester.tap(find.text(AccountText.continueLabel));

    await pumpUntilFound(tester, find.text('Complete your profile'));
    final User user = FirebaseAuth.instance.currentUser!;
    expect(user.providerData.single.providerId, 'apple.com');
    expect(AccountRules.isAppleRelay(user.email), isTrue);
    expect(user.emailVerified, isTrue);
    expect(firebase.identity.currentUser?.method, SignInMethod.apple);
    await FirebaseAuth.instance.signOut();
  });

  testWidgets('backing out of the test Apple ID signs nobody in', (
    WidgetTester tester,
  ) async {
    await FirebaseAuth.instance.signOut();
    await tester.pumpWidget(app());
    await openSignIn(tester);
    await tester.tap(appleButton);
    await pumpUntilFound(tester, find.text(AccountText.emulatorAppleTitle));
    await tester.tap(find.text(AccountText.cancel));
    await tester.pump(const Duration(seconds: 1));
    expect(FirebaseAuth.instance.currentUser, isNull);
    expect(find.byType(AccountNotice), findsNothing);
  });

  test('an Apple account is confirmed with Apple again and deleted through '
      'OP-12', () async {
    await FirebaseAuth.instance.signOut();
    final EmulatorAppleAccount account = EmulatorAppleAccount(
      email: 'delete-apple-$stamp@example.test',
    );
    final AccountAuthService auth = AccountAuthService(
      firebase.identity,
      backend: firebase.backend,
      apple: EmulatorAppleAccounts(FirebaseAuth.instance, () async => account),
    );
    expect(await auth.signInWithApple(), isA<Ok<void>>());
    final String uid = FirebaseAuth.instance.currentUser!.uid;

    expect(await auth.deleteAccount(), isA<Ok<void>>());
    expect(FirebaseAuth.instance.currentUser, isNull);

    // The same Apple ID now makes a new account: the old one is gone.
    expect(await auth.signInWithApple(), isA<Ok<void>>());
    expect(FirebaseAuth.instance.currentUser!.uid, isNot(uid));
    await auth.signOut();
  });
}
