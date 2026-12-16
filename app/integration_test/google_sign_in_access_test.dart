// MOD03-P3-T02 on a device against the local Auth, Firestore and Functions
// emulators: Google Sign-In through the real FirebaseIdentityProvider with
// the emulator's test token, and the access state the router's guard reads
// (FR-AUTH-005, FR-AUTH-010, OQ-03, OQ-04). An email reader goes the same
// way, for comparison. Synthetic values only (DEC-024).
//
// Run with the emulators started from `backend/` and `config/public` seeded
// (the required profile fields), then, from `app/`:
//   flutter test integration_test/google_sign_in_access_test.dart -d <id>
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/config/firebase_settings.dart';
import 'package:mfw_app/features/account/account.dart';

const String _definedHost = String.fromEnvironment('MFW_EMULATOR_HOST');

String get emulatorHost => _definedHost.isNotEmpty
    ? _definedHost
    : (Platform.isAndroid ? '10.0.2.2' : '127.0.0.1');

/// Marks [uid]'s address verified in the Auth emulator, as the reader would
/// by opening the email.
Future<void> verifyInEmulator(String uid) async {
  final HttpClient http = HttpClient();
  final HttpClientRequest request = await http.postUrl(
    Uri.parse(
      'http://$emulatorHost:9099/identitytoolkit.googleapis.com/v1/'
      'projects/${FirebaseSettings.emulatorProjectId}/accounts:update',
    ),
  );
  request.headers
    ..set(HttpHeaders.authorizationHeader, 'Bearer owner')
    ..contentType = ContentType.json;
  request.write(
    jsonEncode(<String, Object>{'localId': uid, 'emailVerified': true}),
  );
  final HttpClientResponse response = await request.close();
  await response.drain<void>();
  http.close();
  if (response.statusCode >= 300) {
    throw StateError('verify: ${response.statusCode}');
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseIdentityProvider identity;
  late AccountAuthService auth;
  EmulatorGoogleAccount? nextGoogle;
  final String stamp = DateTime.now().millisecondsSinceEpoch.toString();

  Future<AccessState> settledState() => auth
      .watchAccessState()
      .firstWhere((AccessState state) => state != AccessState.signedOut)
      .timeout(const Duration(seconds: 30));

  setUpAll(() async {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: FirebaseSettings.emulatorApiKey,
        appId: Platform.isAndroid ? '1:0:android:0' : '1:0:ios:0',
        messagingSenderId: '0',
        projectId: FirebaseSettings.emulatorProjectId,
      ),
    );
    final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
    await firebaseAuth.useAuthEmulator(emulatorHost, 9099);
    final FirebaseFirestore firestore = FirebaseFirestore.instance
      ..useFirestoreEmulator(emulatorHost, 8080);
    final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
      region: FirebaseSettings.functionsRegion,
    )..useFunctionsEmulator(emulatorHost, 5001);
    identity = FirebaseIdentityProvider(firebaseAuth);
    final AccountProfileRepository profiles = AccountProfileRepository(
      identity,
      FirebaseBackendCalls(functions),
      FirestoreProfileDocuments(firestore),
    );
    auth = AccountAuthService(
      identity,
      profileStatus: profiles.watchStatus,
      google: EmulatorGoogleAccounts(() async => nextGoogle),
    );
    await auth.signOut();
  });

  test('a new Google reader with a verified address reaches the profile '
      'step (OQ-03)', () async {
    nextGoogle = EmulatorGoogleAccount(
      email: 'google-$stamp@example.test',
      verified: true,
    );
    expect(await auth.signInWithGoogle(), isA<Ok<void>>());
    expect(identity.currentUser?.method, SignInMethod.google);
    expect(await settledState(), AccessState.profileIncomplete);

    expect(await auth.reauthenticateWithGoogle(), isA<Ok<void>>());
    await auth.signOut();
  });

  test('an address Google has not verified reaches the verify step '
      '(OQ-04)', () async {
    nextGoogle = EmulatorGoogleAccount(
      email: 'unverified-$stamp@example.test',
      verified: false,
    );
    expect(await auth.signInWithGoogle(), isA<Ok<void>>());
    expect(await settledState(), AccessState.emailUnverified);
    await auth.signOut();
  });

  test(
    'a verified email reader reaches the profile step the same way',
    () async {
      expect(
        await auth.registerWithEmail(
          email: 'email-$stamp@example.test',
          password: 'synthetic-password-1',
        ),
        isA<Ok<void>>(),
      );
      await verifyInEmulator(identity.currentUser!.uid);
      expect(await auth.reloadVerificationStatus(), isA<Ok<void>>());
      expect(await settledState(), AccessState.profileIncomplete);
      await auth.signOut();
    },
  );
}
