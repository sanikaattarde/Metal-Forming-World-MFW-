import 'package:flutter/material.dart';

import '../data/emulator_apple_accounts.dart';
import '../data/emulator_google_accounts.dart';
import '../domain/account_rules.dart';
import 'account_text.dart';

/// Asks for the test Google account on the local emulators (ENV-LOCAL
/// only, MOD03-P3-T02): an address and whether Google verified it (OQ-04).
/// Returns null when the developer cancels. Never shown in a test or
/// production build, where the platform's own Google picker runs.
Future<EmulatorGoogleAccount?> showEmulatorGoogleDialog(BuildContext context) =>
    showDialog<EmulatorGoogleAccount>(
      context: context,
      builder: (BuildContext context) => const _EmulatorGoogleDialog(),
    );

class _EmulatorGoogleDialog extends StatefulWidget {
  const _EmulatorGoogleDialog();

  @override
  State<_EmulatorGoogleDialog> createState() => _EmulatorGoogleDialogState();
}

class _EmulatorGoogleDialogState extends State<_EmulatorGoogleDialog> {
  final TextEditingController _email = TextEditingController();
  bool _verified = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _continue() {
    final String email = _email.text.trim();
    if (!AccountRules.isEmail(email)) {
      setState(() => _error = AccountText.emailInvalid);
      return;
    }
    Navigator.of(context)
        .pop(EmulatorGoogleAccount(email: email, verified: _verified));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AccountText.emulatorGoogleTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(AccountText.emulatorGoogleBody),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            decoration: InputDecoration(
              labelText: AccountText.email,
              errorText: _error,
            ),
            onSubmitted: (_) => _continue(),
          ),
          SwitchListTile(
            value: _verified,
            onChanged: (bool value) => setState(() => _verified = value),
            contentPadding: EdgeInsets.zero,
            title: const Text(AccountText.emulatorGoogleVerified),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AccountText.cancel),
        ),
        FilledButton(
          onPressed: _continue,
          child: const Text(AccountText.continueLabel),
        ),
      ],
    );
  }
}

/// Asks for the test Apple ID on the local emulators (ENV-LOCAL only,
/// CHG-06): an address, and whether to hide it behind Apple's private
/// relay. Returns null when the developer cancels. Never shown in a test or
/// production build, where Apple's own sheet runs.
Future<EmulatorAppleAccount?> showEmulatorAppleDialog(BuildContext context) =>
    showDialog<EmulatorAppleAccount>(
      context: context,
      builder: (BuildContext context) => const _EmulatorAppleDialog(),
    );

class _EmulatorAppleDialog extends StatefulWidget {
  const _EmulatorAppleDialog();

  @override
  State<_EmulatorAppleDialog> createState() => _EmulatorAppleDialogState();
}

class _EmulatorAppleDialogState extends State<_EmulatorAppleDialog> {
  final TextEditingController _email = TextEditingController();
  bool _hide = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _continue() {
    final String email = _email.text.trim();
    if (!AccountRules.isEmail(email)) {
      setState(() => _error = AccountText.emailInvalid);
      return;
    }
    Navigator.of(context)
        .pop(EmulatorAppleAccount(email: email, hideEmail: _hide));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AccountText.emulatorAppleTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(AccountText.emulatorAppleBody),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            decoration: InputDecoration(
              labelText: AccountText.email,
              errorText: _error,
            ),
            onSubmitted: (_) => _continue(),
          ),
          SwitchListTile(
            value: _hide,
            onChanged: (bool value) => setState(() => _hide = value),
            contentPadding: EdgeInsets.zero,
            title: const Text(AccountText.emulatorAppleHideEmail),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AccountText.cancel),
        ),
        FilledButton(
          onPressed: _continue,
          child: const Text(AccountText.continueLabel),
        ),
      ],
    );
  }
}
