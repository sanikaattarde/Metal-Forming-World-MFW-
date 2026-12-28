import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../contracts/contracts.dart';
import '../core/config/app_config.dart';
import '../features/account/account.dart';
import '../features/notifications/notifications.dart';
import '../core/ui/adaptive.dart';
import 'router.dart';
import 'routes.dart';

/// The account screens of MOD-03 and MOD-04 for the route table, over
/// [auth] and, when Firebase has started, [profiles]; and the notification
/// choices of MOD-11 inside settings when [notifications] exists. Screens
/// take their dependencies through their constructors (DEC-013); navigation
/// stays here, in the shell.
///
/// Each page inside settings is built in one place, `page`, for its own
/// route and for the pane beside the list on a tablet.
RouteScreens accountScreens({
  required AuthService auth,
  required ValueListenable<AccessState> accessState,
  AccountProfileRepository? profiles,
  AppConfig? config,
  LinkOpener? links,
  String? Function()? email,
  DeviceNotificationService? notifications,
  Widget? readerMode,
  bool showGoogle = false,
  bool showApple = false,
  SignInMethod? Function()? sessionMethod,
}) {
  // CFG-07, shown where the reader accepts them (MOD04-P2-T02).
  final Widget? policyLinks = links == null
      ? null
      : PolicyLinks(
          privacyPolicy: config?.privacyPolicy,
          termsOfUse: config?.termsOfUse,
          opener: links,
        );
  final Set<SettingsPage> pages = <SettingsPage>{
    if (notifications != null) SettingsPage.notifications,
    if (profiles != null) SettingsPage.profile,
    SettingsPage.deleteAccount,
  };
  // [leave] goes back to the list. Beside the list there is no Back control.
  Widget page(SettingsPage page, VoidCallback leave, {required bool beside}) =>
      switch (page) {
        SettingsPage.notifications => NotificationSettingsScreen(
          notifications: notifications!,
          onBack: beside ? null : leave,
        ),
        SettingsPage.deleteAccount => DeleteAccountScreen(
          auth: auth,
          onKeep: leave,
          sessionMethod: sessionMethod?.call() ?? SignInMethod.email,
        ),
        SettingsPage.profile => ProfileScreen(
          forms: profiles!,
          profiles: profiles,
          email: email?.call(),
          consentLinks: policyLinks,
          onBack: beside ? null : leave,
        ),
      };
  return <AppScreen, ScreenBuilder>{
    AppScreen.signIn: (BuildContext context, GoRouterState state) =>
        SignInScreen(
          auth: auth,
          onRegister: () => context.go(keepFrom(AppRoutes.register, state)),
          onForgotPassword: () =>
              context.go(keepFrom(AppRoutes.passwordReset, state)),
          showGoogle: showGoogle,
          showApple: showApple,
        ),
    AppScreen.passwordReset: (BuildContext context, GoRouterState state) =>
        PasswordResetScreen(
          auth: auth,
          onBackToSignIn: () => context.go(keepFrom(AppRoutes.signIn, state)),
        ),
    AppScreen.register: (BuildContext context, GoRouterState state) =>
        RegisterScreen(
          auth: auth,
          profiles: profiles,
          policyLinks: policyLinks,
          onSignIn: () => context.go(keepFrom(AppRoutes.signIn, state)),
          showGoogle: showGoogle,
          showApple: showApple,
        ),
    AppScreen.verifyEmail: (BuildContext context, GoRouterState state) =>
        VerifyEmailScreen(auth: auth),
    if (profiles != null)
      AppScreen.completeProfile: (BuildContext context, GoRouterState state) =>
          CompleteProfileScreen(
            forms: profiles,
            profiles: profiles,
            consentLinks: policyLinks,
          ),
    if (links != null)
      AppScreen.settings: (BuildContext context, GoRouterState state) =>
          SettingsRoute(
            accessState: accessState,
            pages: pages,
            onGo: (SettingsPage page) => context.go(page.route),
            list: (SettingsPage? selected, ValueChanged<SettingsPage> open) =>
                SettingsScreen(
                  auth: auth,
                  links: links,
                  privacyPolicy: config?.privacyPolicy,
                  termsOfUse: config?.termsOfUse,
                  selected: selected,
                  onOpenProfile: () => open(SettingsPage.profile),
                  onSignIn: () => context.go(AppRoutes.signIn),
                  onDeleteAccount: () => open(SettingsPage.deleteAccount),
                  notifications: notifications == null
                      ? null
                      : NotificationSettingsTile(
                          selected: selected == SettingsPage.notifications,
                          onOpen: () => open(SettingsPage.notifications),
                        ),
                  readerMode: readerMode,
                ),
            pane: (SettingsPage shown, VoidCallback close) =>
                page(shown, close, beside: true),
          ),
    for (final SettingsPage each in pages)
      each.screen: (BuildContext context, GoRouterState state) =>
          page(each, () => context.go(AppRoutes.settings), beside: false),
  };
}

/// Where each page inside settings sits when it has its own route.
extension on SettingsPage {
  AppScreen get screen => switch (this) {
    SettingsPage.profile => AppScreen.profile,
    SettingsPage.notifications => AppScreen.notificationSettings,
    SettingsPage.deleteAccount => AppScreen.deleteAccount,
  };

  String get route => switch (this) {
    SettingsPage.profile => AppRoutes.profile,
    SettingsPage.notifications => AppRoutes.notificationSettings,
    SettingsPage.deleteAccount => AppRoutes.deleteAccount,
  };
}

/// [path] with the `from` of [state] kept, so that moving between the
/// sign-in steps still returns the reader where they were going.
String keepFrom(String path, GoRouterState state) {
  final String? from = state.uri.queryParameters['from'];
  return from == null
      ? path
      : Uri(
          path: path,
          queryParameters: <String, String>{'from': from},
        ).toString();
}

/// SCR-A-07 with its pages. On a phone each page opens over the list
/// through [onGo]. When the screen is wide enough for two panes (a tablet,
/// PROPOSED for M2, 15 November 2026), the chosen page opens beside the
/// list instead: the notification choices first, when they exist.
class SettingsRoute extends StatefulWidget {
  /// Creates the route's screen.
  const SettingsRoute({
    required this.accessState,
    required this.pages,
    required this.list,
    required this.pane,
    required this.onGo,
    super.key,
  });

  /// The access state: a signed-out reader has no profile to see and no
  /// account to delete, so those pages close with the session.
  final ValueListenable<AccessState> accessState;

  /// The pages this build has.
  final Set<SettingsPage> pages;

  /// The settings list, with the page marked as open and the way to open
  /// one.
  final Widget Function(SettingsPage? selected, ValueChanged<SettingsPage> open)
  list;

  /// A page beside the list, and the way to close it.
  final Widget Function(SettingsPage page, VoidCallback close) pane;

  /// Opens a page on a phone.
  final ValueChanged<SettingsPage> onGo;

  @override
  State<SettingsRoute> createState() => _SettingsRouteState();
}

class _SettingsRouteState extends State<SettingsRoute> {
  SettingsPage? _selected;

  @override
  void initState() {
    super.initState();
    widget.accessState.addListener(_closeAccountPages);
  }

  @override
  void dispose() {
    widget.accessState.removeListener(_closeAccountPages);
    super.dispose();
  }

  void _closeAccountPages() {
    if (widget.accessState.value == AccessState.signedOut &&
        _selected != SettingsPage.notifications) {
      setState(() => _selected = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!fitsTwoPanes(constraints)) {
          return widget.list(null, widget.onGo);
        }
        final SettingsPage? shown =
            _selected ??
            (widget.pages.contains(SettingsPage.notifications)
                ? SettingsPage.notifications
                : null);
        return TwoPane(
          list: widget.list(shown, (SettingsPage page) {
            if (widget.pages.contains(page)) {
              setState(() => _selected = page);
            } else {
              widget.onGo(page);
            }
          }),
          detail: shown == null
              ? const EmptyPane(
                  icon: Icons.settings_outlined,
                  text: SettingsSplitText.choose,
                )
              : KeyedSubtree(
                  key: ValueKey<SettingsPage>(shown),
                  child: widget.pane(
                    shown,
                    () => setState(() => _selected = null),
                  ),
                ),
        );
      },
    );
  }
}

/// User-facing text of the tablet settings layout. PROPOSED for M2.
abstract final class SettingsSplitText {
  /// The empty page pane.
  static const String choose = 'Choose a setting to see it here.';
}
