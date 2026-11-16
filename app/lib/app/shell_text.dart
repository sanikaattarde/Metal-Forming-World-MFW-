/// User-facing text of the shell, kept together (`CODING_STANDARDS.md`
/// section 9).
///
/// PROPOSED for M2: the editorial wording of
/// 15 November 2026, which MFW approves with the screens (MOD16-P2-T01).
abstract final class ShellText {
  /// Title of SCR-A-10.
  static const String home = 'Home';

  /// Title of SCR-A-11.
  static const String catalogue = 'All editions';

  /// Title of SCR-A-12.
  static const String issue = 'Edition';

  /// Title of SCR-A-14.
  static const String reader = 'Reader';

  /// Title of SCR-A-15.
  static const String downloads = 'Downloads';

  /// Title of SCR-A-16 and SCR-A-17.
  static const String library = 'Library';

  /// Title of SCR-A-18.
  static const String news = 'News';

  /// Title of SCR-A-19.
  static const String newsArticle = 'Article';

  /// Title of SCR-A-01.
  static const String signIn = 'Sign in';

  /// Title of SCR-A-02.
  static const String register = 'Register';

  /// SCR-A-04's placeholder title.
  static const String passwordReset = 'Reset your password';

  /// Title of SCR-A-03.
  static const String verifyEmail = 'Verify email';

  /// Title of SCR-A-05.
  static const String completeProfile = 'Complete profile';

  /// Title of SCR-A-07.
  static const String settings = 'Settings';

  /// SCR-A-08's placeholder title.
  static const String deleteAccount = 'Delete account';

  /// SCR-A-21.
  static const String notifications = 'Notifications';

  /// SCR-A-06's placeholder title.
  static const String profile = 'Your profile';

  /// Title of SCR-A-22.
  static const String notFound = 'Not found';

  /// Body of SCR-A-22.
  static const String notFoundBody = 'This page does not exist.';

  /// The action of SCR-A-22 that goes home.
  static const String goHome = 'Go to home';

  /// Body of a screen whose design waits for M2.
  static const String placeholderBody =
      'This part of the app is not available in this version.';

  /// Shown until the access state is known.
  static const String loading = 'Loading';

  /// Shown when the access state cannot be read.
  static const String shellError = 'The app could not check your sign-in.';

  /// The retry action.
  static const String retry = 'Retry';
}
