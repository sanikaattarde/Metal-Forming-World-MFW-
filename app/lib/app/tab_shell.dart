import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/ui/adaptive.dart';
import 'shell_text.dart';

/// The app's five tabs, from the reader frames (READER_SCREEN_DESIGNS
/// section 4, PROPOSED for M2): Home, News, Library, Downloads and
/// Settings. The order follows the route branches of `buildRouter`.
///
/// On a phone they sit in a bar at the bottom. From the rail width
/// ([MfwBreakpoints.rail], a tablet) they move to a rail down the left
/// edge, with every label shown (PROPOSED for M2, 15 November 2026).
///
/// Library and Downloads need full access, so the guard sends a visitor who
/// taps them to the missing step (DEC-014).
class TabShell extends StatelessWidget {
  /// Creates the shell around [shell].
  const TabShell({required this.shell, super.key});

  /// The branch navigators.
  final StatefulNavigationShell shell;

  /// The tabs: icon, selected icon and label.
  static const List<(IconData, IconData, String)> tabs =
      <(IconData, IconData, String)>[
        (Icons.home_outlined, Icons.home, ShellText.home),
        (Icons.article_outlined, Icons.article, ShellText.news),
        (Icons.bookmark_border, Icons.bookmark, ShellText.library),
        (Icons.download_outlined, Icons.download, ShellText.downloads),
        (Icons.settings_outlined, Icons.settings, ShellText.settings),
      ];

  // Tapping the open tab again returns it to its first page.
  void _select(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    if (showsRail(context)) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: _select,
                labelType: NavigationRailLabelType.all,
                groupAlignment: -1,
                destinations: <NavigationRailDestination>[
                  for (final (IconData icon, IconData selected, String label)
                      in tabs)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: Text(label),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _select,
        destinations: <NavigationDestination>[
          for (final (IconData icon, IconData selected, String label) in tabs)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}
