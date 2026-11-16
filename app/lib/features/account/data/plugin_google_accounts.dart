import 'package:google_sign_in/google_sign_in.dart';

import '../domain/google_accounts.dart';
import '../domain/identity_provider.dart';

/// [GoogleAccounts] through the `google_sign_in` plugin: the platform's own
/// account picker on Android and iOS (MOD03-P3-T02).
///
/// Thin on purpose: it runs only on a device, with MFW's OAuth clients
/// (CFG-09). [iosClientId] is the iOS client, and [webClientId] the web
/// client whose audience Firebase checks; Android needs it to issue an ID
/// token. iOS also needs the reversed iOS client ID as a URL scheme in
/// `Info.plist`, which is added once MFW's client exists.
final class PluginGoogleAccounts implements GoogleAccounts {
  /// Creates the source for the given clients.
  PluginGoogleAccounts({this.iosClientId, this.webClientId});

  /// The iOS OAuth client ID, or null on Android.
  final String? iosClientId;

  /// The web OAuth client ID (the server client).
  final String? webClientId;

  Future<void>? _ready;

  Future<void> _initialize() => _ready ??= GoogleSignIn.instance.initialize(
    clientId: iosClientId,
    serverClientId: webClientId,
  );

  @override
  Future<String> pickIdToken() async {
    try {
      await _initialize();
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate();
      final String? token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw const IdentityError(GoogleAccounts.failed);
      }
      return token;
    } on GoogleSignInException catch (error) {
      throw IdentityError(switch (error.code) {
        GoogleSignInExceptionCode.canceled => GoogleAccounts.cancelled,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          GoogleAccounts.notConfigured,
        _ => GoogleAccounts.failed,
      });
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _initialize();
      await GoogleSignIn.instance.signOut();
    } on Object {
      // Nothing to forget, or the plugin is not set up: either way the
      // Firebase session, which is what counts, is already gone.
    }
  }
}
