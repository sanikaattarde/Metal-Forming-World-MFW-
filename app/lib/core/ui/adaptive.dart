import 'package:flutter/material.dart';

import '../../app/theme/mfw_tokens.dart';

/// The widths at which the app changes its layout for tablets (PROPOSED
/// for M2, 15 November 2026; MFW approves the screens at M2, OQ-63). Phones
/// keep the layouts of the reader and account frames.
abstract final class MfwBreakpoints {
  /// From this window width the tab bar becomes a side rail: Material's
  /// medium window class, which every tablet reaches in portrait.
  static const double rail = 600;

  /// From this width of a screen's own area, Home, edition details, News
  /// and Settings show two panes side by side.
  static const double twoPane = 720;

  /// The widest a column of text or a form grows, so lines stay readable.
  static const double readable = 600;

  /// The width of the list pane in a two-pane layout.
  static const double listPane = 360;
}

/// Whether the window is wide enough for the side rail.
bool showsRail(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= MfwBreakpoints.rail;

/// Builds [narrow] or [wide] from the width this widget is given, so a
/// screen inside a pane or beside the rail measures its own area.
class WidthSwitch extends StatelessWidget {
  /// Creates the switch at [breakpoint].
  const WidthSwitch({
    required this.narrow,
    required this.wide,
    this.breakpoint = MfwBreakpoints.twoPane,
    super.key,
  });

  /// Built below [breakpoint].
  final WidgetBuilder narrow;

  /// Built at or above [breakpoint].
  final WidgetBuilder wide;

  /// The width that switches the layout.
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) =>
        constraints.maxWidth >= breakpoint ? wide(context) : narrow(context),
  );
}

/// Whether a two-pane layout fits in [constraints].
bool fitsTwoPanes(BoxConstraints constraints) =>
    constraints.maxWidth >= MfwBreakpoints.twoPane;

/// A list pane of fixed width beside a detail pane that takes the rest,
/// with a hairline between them.
class TwoPane extends StatelessWidget {
  /// Creates the layout.
  const TwoPane({
    required this.list,
    required this.detail,
    this.listWidth = MfwBreakpoints.listPane,
    super.key,
  });

  /// The left pane.
  final Widget list;

  /// The right pane.
  final Widget detail;

  /// The left pane's width.
  final double listWidth;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(width: listWidth, child: list),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(child: detail),
      ],
    );
  }
}

/// Centres [child] and keeps it no wider than [maxWidth], so a form or a
/// column of text does not stretch across a tablet.
class ReadableWidth extends StatelessWidget {
  /// Creates the column.
  const ReadableWidth({
    required this.child,
    this.maxWidth = MfwBreakpoints.readable,
    super.key,
  });

  /// The content.
  final Widget child;

  /// The widest the content grows.
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// The padding that centres a list's content in a column no wider than
/// [maxWidth] inside [width], with the phone margin at least.
EdgeInsets readablePadding(
  double width, {
  double maxWidth = MfwBreakpoints.readable,
  double vertical = MfwSpace.lg,
}) {
  final double side = width > maxWidth + 2 * MfwSpace.lg
      ? (width - maxWidth) / 2
      : MfwSpace.lg;
  return EdgeInsets.symmetric(horizontal: side, vertical: vertical);
}

/// Shown in an empty detail pane: an icon and a line saying what to choose.
class EmptyPane extends StatelessWidget {
  /// Creates the pane.
  const EmptyPane({required this.icon, required this.text, super.key});

  /// The icon above the text.
  final IconData icon;

  /// What to choose.
  final String text;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: MfwColours.inputFill,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(MfwSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 40, color: MfwColours.body),
              const SizedBox(height: MfwSpace.md),
              Text(text, style: MfwType.body, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
