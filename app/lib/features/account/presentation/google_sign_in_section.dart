import 'package:flutter/material.dart';

import '../../../contracts/contracts.dart';
import '../../../core/errors/failure_messages.dart';
import 'account_text.dart';
import 'account_widgets.dart';

/// "Continue with Google" on SCR-A-01 and SCR-A-02 (MOD03-P3-T02;
/// FR-AUTH-005). PROVISIONAL: DEC-006, C-04.
///
/// After a sign-in the access state changes and the router's guard moves
/// on, to the verify step (OQ-04), the profile (OQ-03 working position:
/// a new Google reader completes the same profile, with the consent, on
/// SCR-A-05) or where the reader was going, so this section does not
/// navigate. Backing out of Google's account choice shows nothing.
/// Placeholder visuals: no Google mark until the M2 designs.
class GoogleSignInSection extends StatefulWidget {
  /// Creates the section.
  const GoogleSignInSection({
    super.key,
    required this.auth,
    this.enabled = true,
  });

  /// MOD-03.
  final AuthService auth;

  /// False while the screen's own action runs.
  final bool enabled;

  @override
  State<GoogleSignInSection> createState() => _GoogleSignInSectionState();
}

class _GoogleSignInSectionState extends State<GoogleSignInSection> {
  bool _busy = false;
  String? _notice;

  Future<void> _continue() async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    final Result<void> result = await widget.auth.signInWithGoogle();
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      if (result case Err<void>(:final AppFailure failure)) {
        _notice = switch (failure.code) {
          FailureCode.cancelled => null,
          FailureCode.serviceUnavailable when !failure.retryable =>
            AccountText.googleUnavailable,
          _ => messageFor(failure),
        };
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AccountGap(),
        Row(
          children: <Widget>[
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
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
        OutlinedButton(
          onPressed: _busy || !widget.enabled ? null : _continue,
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'Working',
                  ),
                )
              : const Text(AccountText.continueWithGoogle),
        ),
      ],
    );
  }
}
