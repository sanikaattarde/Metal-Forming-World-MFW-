import 'package:flutter/material.dart';

import '../../../app/theme/mfw_tokens.dart';
import '../../../contracts/contracts.dart';
import '../../../core/errors/failure_messages.dart';
import 'account_text.dart';
import 'account_widgets.dart';

/// "Continue with Google" (MOD03-P3-T02; FR-AUTH-005; PROVISIONAL: DEC-006,
/// C-04) and "Continue with Apple" (CHG-06, iOS only) on SCR-A-01 and
/// SCR-A-02.
///
/// With both offered they sit side by side, half the width each (YG,
/// 2026-11-16); with one, it takes the whole width. Apple's button is black
/// with Apple's mark, as Apple's design rules ask; Google's is the outlined
/// button, with no Google mark until the M2 designs (placeholder visuals).
///
/// After a sign-in the access state changes and the router's guard moves
/// on, to the verify step (OQ-04), the profile (OQ-03 working position:
/// a new reader completes the same profile, with the consent, on SCR-A-05)
/// or where the reader was going, so this section does not navigate.
/// Backing out of Google's account choice or Apple's sheet shows nothing.
class SocialSignInSection extends StatefulWidget {
  /// Creates the section.
  const SocialSignInSection({
    super.key,
    required this.auth,
    this.showGoogle = true,
    this.showApple = false,
    this.enabled = true,
  });

  /// MOD-03.
  final AuthService auth;

  /// Whether to offer Google Sign-In.
  final bool showGoogle;

  /// Whether to offer Sign in with Apple.
  final bool showApple;

  /// False while the screen's own action runs.
  final bool enabled;

  @override
  State<SocialSignInSection> createState() => _SocialSignInSectionState();
}

class _SocialSignInSectionState extends State<SocialSignInSection> {
  SignInMethod? _busy;
  String? _notice;

  Future<void> _continue(SignInMethod method) async {
    setState(() {
      _busy = method;
      _notice = null;
    });
    final Result<void> result = method == SignInMethod.apple
        ? await widget.auth.signInWithApple()
        : await widget.auth.signInWithGoogle();
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = null;
      if (result case Err<void>(:final AppFailure failure)) {
        _notice = switch (failure.code) {
          FailureCode.cancelled => null,
          FailureCode.serviceUnavailable when !failure.retryable =>
            method == SignInMethod.apple
                ? AccountText.appleUnavailable
                : AccountText.googleUnavailable,
          _ => messageFor(failure),
        };
      }
    });
  }

  VoidCallback? _action(SignInMethod method) =>
      _busy != null || !widget.enabled ? null : () => _continue(method);

  @override
  Widget build(BuildContext context) {
    final List<Widget> buttons = <Widget>[
      if (widget.showGoogle)
        _GoogleButton(
          onPressed: _action(SignInMethod.google),
          busy: _busy == SignInMethod.google,
        ),
      if (widget.showApple)
        _AppleButton(
          onPressed: _action(SignInMethod.apple),
          busy: _busy == SignInMethod.apple,
        ),
    ];
    if (buttons.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AccountGap(),
        Row(
          children: <Widget>[
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MfwSpace.md),
              child: Text(
                AccountText.or,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const AccountGap(),
        if (_notice != null) AccountNotice(_notice!),
        if (buttons.length == 1)
          buttons.single
        else
          Row(
            children: <Widget>[
              Expanded(child: buttons.first),
              const SizedBox(width: MfwSpace.md),
              Expanded(child: buttons.last),
            ],
          ),
      ],
    );
  }
}

// Narrower padding than the theme's, so a half-width label still fits; a
// label that does not fit at a large text size is scaled down to the
// button's width rather than cut.
const EdgeInsetsGeometry _compactPadding = EdgeInsets.symmetric(
  horizontal: MfwSpace.sm,
);

Widget _label(IconData? icon, String text, {required bool busy}) {
  if (busy) {
    return const SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        semanticsLabel: 'Working',
      ),
    );
  }
  return FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 20),
          const SizedBox(width: MfwSpace.xs),
        ],
        Text(text, maxLines: 1),
      ],
    ),
  );
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed, required this.busy});

  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const ValueKey<String>('continue-with-google'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(padding: _compactPadding),
      child: _label(null, AccountText.continueWithGoogle, busy: busy),
    );
  }
}

class _AppleButton extends StatelessWidget {
  const _AppleButton({required this.onPressed, required this.busy});

  final VoidCallback? onPressed;
  final bool busy;

  // Apple's black button style: black fill, white mark and label.
  static const Color _black = Color(0xFF000000);

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const ValueKey<String>('continue-with-apple'),
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _black,
        foregroundColor: MfwColours.onAction,
        disabledBackgroundColor: _black.withValues(alpha: 0.4),
        disabledForegroundColor: MfwColours.onAction,
        side: BorderSide.none,
        padding: _compactPadding,
      ),
      child: _label(Icons.apple, AccountText.continueWithApple, busy: busy),
    );
  }
}
