/// The notification screens' wording (SCR-A-20, SCR-A-21).
/// PROPOSED for M2: the editorial wording of
/// 15 November 2026, which MFW approves with the screens (MOD16-P2-T01). The
/// category names are those of CFG-13, in the website's words (OQ-18).
abstract final class NotificationText {
  /// The settings entry and the page title.
  static const String title = 'Notifications';

  /// The settings entry's line.
  static const String settingsLine = 'Choose the updates you receive';

  // SCR-A-20.

  /// The explanation's heading.
  static const String explainHeading =
      'Be the first to know about each new issue';

  /// What the app sends, before the system asks (FR-NOTIF-001).
  static const String explainBody =
      'Metal Forming World can notify you about each new issue, Event '
      'Coverage and Industry News. You choose which, and you can change this '
      'here at any time. Your phone will then ask you to allow '
      'notifications.';

  /// Allow, then the system prompt.
  static const String allow = 'Allow notifications';

  /// Not now.
  static const String notNow = 'Not now';

  // SCR-A-21.

  /// Above the category switches.
  static const String chooseHeading = 'Notify me about';

  /// Notifications blocked in the system settings.
  static const String blocked =
      'Notifications are turned off for MFW in your phone settings. Turn '
      'them on there to receive the categories you choose.';

  /// Notifications not allowed yet.
  static const String notAllowed =
      'Notifications are not allowed yet, so none will arrive.';

  /// Ask the system again.
  static const String askAgain = 'Allow notifications';

  /// A visitor's choices stay on the device (GS-Q46).
  static const String visitorNote =
      'You are not signed in, so these choices are kept on this device only.';

  /// No categories to choose.
  static const String noCategories =
      'No notification categories are available.';

  /// Loading.
  static const String loading = 'Loading notification choices';

  /// The choices could not be loaded.
  static const String loadFailed =
      'Your notification choices could not be loaded. Check the connection '
      'and try again.';

  /// A change could not be saved.
  static const String saveFailed =
      'The change could not be saved. Check the connection and try again.';

  /// A change was saved, but the push service did not take it yet.
  static const String savedNotUpdated =
      'Your choice is saved, but this device could not update its '
      'notifications. The app tries again each time it starts.';

  /// Retry.
  static const String retry = 'Retry';
}
