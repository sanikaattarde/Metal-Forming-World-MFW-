import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../contracts/contracts.dart';
import '../core/config/app_config.dart';
import '../features/account/account.dart';
import '../features/notifications/notifications.dart';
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
        : (BuildContext context, GoRouterState state) => SettingsScreen(
            auth: auth,
            links: links,
            privacyPolicy: config?.privacyPolicy,
            termsOfUse: config?.termsOfUse,
            onOpenProfile: () => context.go(AppRoutes.profile),
            onSignIn: () => context.go(AppRoutes.signIn),
            onDeleteAccount: () => context.go(AppRoutes.deleteAccount),
            notifications: notifications == null
                ? null
                : NotificationSettingsTile(
                    onOpen: () => context.go(AppRoutes.notificationSettings),
                  ),
            readerMode: readerMode,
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
