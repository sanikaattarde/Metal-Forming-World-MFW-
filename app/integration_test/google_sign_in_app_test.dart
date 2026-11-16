// MOD03-P3-T02 through the whole app on a device against the local
// emulators: the real MfwApp, router and screens, with only the Google
// source replaced by a fixed test account (the emulators' test token, as in
// ENV-LOCAL, without the dialog). Synthetic values only (DEC-024).
//
// Run with the emulators started from `backend/` and `config/public` seeded,
// then, from `app/`:
//   flutter test integration_test/google_sign_in_app_test.dart -d <id>
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mfw_app/app/app.dart';
import 'package:mfw_app/app/firebase_bootstrap.dart';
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

Future<void> openSignIn(WidgetTester tester) async {
  await pumpUntilFound(tester, find.text('Settings'));
  await tester.tap(find.text('Settings').last);
  await pumpUntilFound(tester, find.text('Sign in or create an account'));
  await tester.tap(find.text('Sign in or create an account'));
  await pumpUntilFound(tester, find.text(AccountText.continueWithGoogle));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseServices firebase;

  setUpAll(() async {
    firebase = await startFirebase(FirebaseSettings.emulators());
  });

  testWidgets('Continue with Google takes a new verified Google reader to the '
      'profile step (OQ-03)', (WidgetTester tester) async {
    await FirebaseAuth.instance.signOut();
    final String email =
        'app-google-${DateTime.now().millisecondsSinceEpoch}@example.test';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig.fromDefines(const <String, String>{}),
          ),
          firebaseServicesProvider.overrideWithValue(firebase),
          googleAccountsProvider.overrideWithValue(
            EmulatorGoogleAccounts(
              () async => EmulatorGoogleAccount(email: email, verified: true),
            ),
          ),
        ],
        child: const MfwApp(),
      ),
    );

    await openSignIn(tester);
    await tester.tap(find.text(AccountText.continueWithGoogle));

    await pumpUntilFound(tester, find.text('Complete your profile'));
    expect(
      FirebaseAuth.instance.currentUser?.providerData.single.providerId,
      'google.com',
    );
    await FirebaseAuth.instance.signOut();
  });

  testWidgets('on the emulators the test-account dialog signs in the same '
      'way (ENV-LOCAL)', (WidgetTester tester) async {
    await FirebaseAuth.instance.signOut();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig.fromDefines(const <String, String>{}),
          ),
          firebaseServicesProvider.overrideWithValue(firebase),
        ],
        child: const MfwApp(),
      ),
    );
    await openSignIn(tester);
    await tester.tap(find.text(AccountText.continueWithGoogle));
    await pumpUntilFound(tester, find.text(AccountText.emulatorGoogleTitle));
    await tester.enterText(
      find.byType(TextField).last,
      'dialog-${DateTime.now().millisecondsSinceEpoch}@example.test',
    );
    await tester.tap(find.text(AccountText.continueLabel));

    await pumpUntilFound(tester, find.text('Complete your profile'));
    await FirebaseAuth.instance.signOut();
  });
}
