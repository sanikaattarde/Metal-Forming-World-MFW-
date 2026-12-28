import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../contracts/access_state.dart';
import 'access_guard.dart';
import 'placeholder_screens.dart';
import 'routes.dart';
import 'shell_text.dart';
import 'tab_shell.dart';

/// Builds a route's screen.
typedef ScreenBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
);

/// The screens of the route table, each with the title its placeholder shows.
enum AppScreen {
  /// SCR-A-10 (MOD05-P2-T03).
  home(ShellText.home),

  /// SCR-A-11 (MOD05-P2-T01).
  catalogue(ShellText.catalogue),

  /// SCR-A-12 (MOD05-P2-T01).
  issue(ShellText.issue),

  /// SCR-A-14 (MOD07-P2-T01, MOD06-P3-T03).
  reader(ShellText.reader),

  /// SCR-A-15 (MOD06-P2-T02).
  downloads(ShellText.downloads),

  /// SCR-A-16 and SCR-A-17 (MOD08-P2-T01, MOD08-P2-T02).
  library(ShellText.library),

  /// SCR-A-18 (MOD09-P2-T01).
  news(ShellText.news),

  /// SCR-A-19 (MOD09-P2-T01).
  newsArticle(ShellText.newsArticle),

  /// SCR-A-01 (MOD03-P2-T02).
  signIn(ShellText.signIn),

  /// SCR-A-04 (MOD03-P2-T02).
  passwordReset(ShellText.passwordReset),

  /// SCR-A-02 (MOD03-P2-T01).
  register(ShellText.register),

  /// SCR-A-03 (MOD03-P2-T01).
  verifyEmail(ShellText.verifyEmail),

  /// SCR-A-05 (MOD04-P2-T01).
  completeProfile(ShellText.completeProfile),

  /// SCR-A-06 (MOD04-P2-T03).
  profile(ShellText.profile),

  /// SCR-A-07 (MOD04-P2-T04).
  settings(ShellText.settings),

  /// SCR-A-08 (MOD03-P4-T01).
  deleteAccount(ShellText.deleteAccount),

  /// SCR-A-21 with SCR-A-20 (MOD11-P2-T02).
  notificationSettings(ShellText.notifications);

  const AppScreen(this.title);

  /// The placeholder's title.
  final String title;
}

/// The screens that feature tasks have built. One left out shows its
/// placeholder, so a test can build the router with none of them.
typedef RouteScreens = Map<AppScreen, ScreenBuilder>;

/// Builds the route table of `API_AND_MODULE_CONTRACTS.md` section 6.1
/// (PROPOSED), guarded by [redirectFor] on the latest [accessState]. The
/// router checks again whenever it changes (DEC-014).
///
/// A route shows its screen from [screens], or a placeholder without one.
/// Issue details sit under home, so that back from an issue returns there,
/// and the reader sits under the issue.
///
/// [navigatorKey] is the root navigator's key, when something outside the
/// routes needs to show a dialog over them (the emulators' test Google
/// account, MOD03-P3-T02).
GoRouter buildRouter(
  ValueListenable<AccessState> accessState, {
  RouteScreens screens = const <AppScreen, ScreenBuilder>{},
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  late final GoRouter router;
  final GlobalKey<NavigatorState> root =
      navigatorKey ?? GlobalKey<NavigatorState>(debugLabel: 'root');
  // A page that [covers] sits on the root navigator, over the tab bar.
  GoRoute page(
    String path,
    AppScreen screen, {
    bool covers = false,
    List<RouteBase> routes = const <RouteBase>[],
  }) => GoRoute(
    path: path,
    parentNavigatorKey: covers ? root : null,
    builder:
        screens[screen] ??
        (BuildContext context, GoRouterState state) => PlaceholderScreen(
          title: screen.title,
          detail: state.pathParameters.values.firstOrNull,
        ),
    routes: routes,
  );
  StatefulShellBranch tab(GoRoute route) =>
      StatefulShellBranch(routes: <RouteBase>[route]);
  router = GoRouter(
    navigatorKey: root,
    refreshListenable: accessState,
    redirect: (BuildContext context, GoRouterState state) =>
        redirectFor(accessState.value, state.uri),
    errorBuilder: (BuildContext context, GoRouterState state) =>
        NotFoundScreen(onGoHome: () => router.go(AppRoutes.home)),
    routes: <RouteBase>[
      // The five tabs of the reader frames (READER_SCREEN_DESIGNS section 4,
      // PROPOSED). Each keeps its own history. A page opened from a tab
      // (an issue, the reader, an article, account deletion) covers the
      // tab bar, on the root navigator.
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell shell,
        ) => TabShell(shell: shell),
        branches: <StatefulShellBranch>[
          tab(
            page(
              AppRoutes.home,
              AppScreen.home,
              routes: <RouteBase>[
                page(
                  'issues/:issueId',
                  AppScreen.issue,
                  covers: true,
                  routes: <RouteBase>[
                    page('read', AppScreen.reader, covers: true),
                  ],
                ),
              ],
            ),
          ),
          tab(
            page(
              AppRoutes.news,
              AppScreen.news,
              routes: <RouteBase>[
                page(':postId', AppScreen.newsArticle, covers: true),
              ],
            ),
          ),
          tab(page(AppRoutes.library, AppScreen.library)),
          tab(page(AppRoutes.downloads, AppScreen.downloads)),
          tab(
            page(
              AppRoutes.settings,
              AppScreen.settings,
              routes: <RouteBase>[
                page('delete-account', AppScreen.deleteAccount, covers: true),
                page(
                  'notifications',
                  AppScreen.notificationSettings,
                  covers: true,
                ),
              ],
            ),
          ),
        ],
      ),
      page(AppRoutes.catalogue, AppScreen.catalogue),
      page(AppRoutes.signIn, AppScreen.signIn),
      page(AppRoutes.passwordReset, AppScreen.passwordReset),
      page(AppRoutes.register, AppScreen.register),
      page(AppRoutes.verifyEmail, AppScreen.verifyEmail),
      page(AppRoutes.completeProfile, AppScreen.completeProfile),
      page(AppRoutes.profile, AppScreen.profile),
    ],
  );
  return router;
}
