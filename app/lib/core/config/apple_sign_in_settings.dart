/// Whether this build offers Sign in with Apple (CHG-06, iOS only). Off in
/// every build until MFW's Apple Developer account has the capability for
/// the app's bundle ID, the signed build carries the entitlement, Firebase
/// has the Apple provider, and the change request is approved. On the
/// local emulators the Apple button uses a test Apple ID instead
/// (ENV-LOCAL), whatever this says.
final class AppleSignInSettings {
  /// Creates the settings.
  const AppleSignInSettings({this.enabled = false});

  /// Reads [defines]. Only `true` turns it on; anything else, including
  /// `replace-me` or nothing, leaves it off.
  factory AppleSignInSettings.fromDefines(Map<String, String> defines) =>
      AppleSignInSettings(
        enabled: (defines[enabledKey] ?? '').trim().toLowerCase() == 'true',
      );

  /// Reads the settings passed to this build.
  factory AppleSignInSettings.fromEnvironment() =>
      AppleSignInSettings.fromDefines(const <String, String>{
        enabledKey: String.fromEnvironment(enabledKey),
      });

  /// Whether the build setting turns Sign in with Apple on.
  final bool enabled;

  /// Whether Sign in with Apple can run here: turned on, and on iOS
  /// ([ios] true) only.
  bool isOnFor({required bool ios}) => enabled && ios;

  /// The build setting's define. Not yet a CFG item: that waits for CHG-06.
  static const String enabledKey = 'MFW_APPLE_SIGN_IN_ENABLED';
}
