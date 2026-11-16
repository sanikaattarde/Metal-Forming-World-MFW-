import 'dart:async';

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
RouteScreens accountScreens({
  required AuthService auth,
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
  return RouteScreens(
    signIn: (BuildContext context, GoRouterState state) => SignInScreen(
      auth: auth,
      onRegister: () => context.go(keepFrom(AppRoutes.register, state)),
      onForgotPassword: () =>
          context.go(keepFrom(AppRoutes.passwordReset, state)),
      showGoogle: showGoogle,
      showApple: showApple,
    ),
    passwordReset: (BuildContext context, GoRouterState state) =>
        PasswordResetScreen(
          auth: auth,
          onBackToSignIn: () => context.go(keepFrom(AppRoutes.signIn, state)),
        ),
    register: (BuildContext context, GoRouterState state) => RegisterScreen(
      auth: auth,
      profiles: profiles,
      policyLinks: policyLinks,
      onSignIn: () => context.go(keepFrom(AppRoutes.signIn, state)),
      showGoogle: showGoogle,
      showApple: showApple,
    ),
    verifyEmail: (BuildContext context, GoRouterState state) =>
        VerifyEmailScreen(auth: auth),
    completeProfile: profiles == null
        ? null
        : (BuildContext context, GoRouterState state) => CompleteProfileScreen(
            forms: profiles,
            profiles: profiles,
            consentLinks: policyLinks,
          ),
    settings: links == null
        ? null
        : (BuildContext context, GoRouterState state) => SettingsRoute(
            auth: auth,
            hasNotifications: notifications != null,
            hasProfile: profiles != null,
            onGo: (SettingsPage page) => context.go(switch (page) {
              SettingsPage.profile => AppRoutes.profile,
              SettingsPage.notifications => AppRoutes.notificationSettings,
              SettingsPage.deleteAccount => AppRoutes.deleteAccount,
            }),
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
            pane: (SettingsPage page, VoidCallback close) => switch (page) {
              SettingsPage.notifications => NotificationSettingsScreen(
                notifications: notifications!,
              ),
              SettingsPage.deleteAccount => DeleteAccountScreen(
                auth: auth,
                onKeep: close,
              ),
              SettingsPage.profile => ProfileScreen(
                forms: profiles!,
                profiles: profiles,
                email: email?.call(),
                consentLinks: policyLinks,
              ),
            },
          ),
    notificationSettings: notifications == null
        ? null
        : (BuildContext context, GoRouterState state) =>
              NotificationSettingsScreen(
                notifications: notifications,
                onBack: () => context.go(AppRoutes.settings),
              ),
    deleteAccount: (BuildContext context, GoRouterState state) =>
        DeleteAccountScreen(
          auth: auth,
          onKeep: () => context.go(AppRoutes.settings),
          sessionMethod: sessionMethod?.call() ?? SignInMethod.email,
        ),
    profile: profiles == null
        ? null
        : (BuildContext context, GoRouterState state) => ProfileScreen(
            forms: profiles,
            profiles: profiles,
            email: email?.call(),
            consentLinks: policyLinks,
            onBack: () => context.go(AppRoutes.settings),
          ),
  );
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
    required this.auth,
    required this.list,
    required this.pane,
    required this.onGo,
    required this.hasNotifications,
    required this.hasProfile,
    super.key,
  });

  /// MOD-03, to close the account pages at sign-out.
  final AuthService auth;

  /// The settings list, with the page marked as open and the way to open
  /// one.
  final Widget Function(SettingsPage? selected, ValueChanged<SettingsPage> open)
  list;

  /// A page beside the list, and the way to close it.
  final Widget Function(SettingsPage page, VoidCallback close) pane;

  /// Opens a page on a phone.
  final ValueChanged<SettingsPage> onGo;

  /// Whether the notification choices exist (MOD-11).
  final bool hasNotifications;

  /// Whether the profile page exists (MOD-04).
  final bool hasProfile;

  @override
  State<SettingsRoute> createState() => _SettingsRouteState();
}

class _SettingsRouteState extends State<SettingsRoute> {
  SettingsPage? _selected;
  late final StreamSubscription<AuthSession?> _sessions;

  @override
  void initState() {
    super.initState();
    _sessions = widget.auth.watchSession().listen((AuthSession? session) {
      // A signed-out reader has no profile or account to delete.
      if (session == null &&
          _selected != SettingsPage.notifications &&
          mounted) {
        setState(() => _selected = null);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_sessions.cancel());
    super.dispose();
  }

  bool _available(SettingsPage page) => switch (page) {
    SettingsPage.notifications => widget.hasNotifications,
    SettingsPage.profile => widget.hasProfile,
    SettingsPage.deleteAccount => true,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!fitsTwoPanes(constraints)) {
          return widget.list(null, widget.onGo);
        }
        final SettingsPage? shown =
            _selected ??
            (widget.hasNotifications ? SettingsPage.notifications : null);
        return TwoPane(
          list: widget.list(shown, (SettingsPage page) {
            if (_available(page)) {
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
