/// CFG-09, the Google Sign-In clients in MFW's cloud project (MOD03-P3-T02).
/// Public identifiers, not secrets: an OAuth client ID is part of every
/// sign-in request. They come from MFW's OAuth set-up, which does not exist
/// yet (OQ-42), so they are unset in every build today.
///
/// The Google button shows only where the platform's client is set, so a
/// build without it never offers a sign-in that cannot work. On the local
/// emulators the button uses a test account instead (ENV-LOCAL).
final class GoogleSignInSettings {
  /// Creates the settings.
  const GoogleSignInSettings({this.iosClientId, this.webClientId});

  /// Reads [defines]. A value that is empty or still `replace-me` counts
  /// as not set.
  factory GoogleSignInSettings.fromDefines(Map<String, String> defines) {
    String? read(String key) {
      final String value = (defines[key] ?? '').trim();
      return value.isEmpty || value == 'replace-me' ? null : value;
    }

    return GoogleSignInSettings(
      iosClientId: read(iosClientIdKey),
      webClientId: read(webClientIdKey),
    );
  }

  /// Reads the settings passed to this build.
  factory GoogleSignInSettings.fromEnvironment() =>
      GoogleSignInSettings.fromDefines(const <String, String>{
        iosClientIdKey: String.fromEnvironment(iosClientIdKey),
        webClientIdKey: String.fromEnvironment(webClientIdKey),
      });

  /// The iOS OAuth client ID.
  final String? iosClientId;

  /// The web OAuth client ID, whose audience Firebase checks. Android needs
  /// it to get an ID token.
  final String? webClientId;

  /// Whether Google Sign-In can run on Android ([android] true) or iOS.
  bool isSetFor({required bool android}) =>
      android ? webClientId != null : iosClientId != null;

  /// The iOS client's define.
  static const String iosClientIdKey = 'CFG_09_GOOGLE_IOS_CLIENT_ID';

  /// The web client's define.
  static const String webClientIdKey = 'CFG_09_GOOGLE_WEB_CLIENT_ID';
}
