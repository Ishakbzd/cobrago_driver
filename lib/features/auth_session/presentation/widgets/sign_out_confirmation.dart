import 'package:cobrago_driver/core/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Asks the driver to confirm a sign-out, then reports the answer
/// (`DRV-F01` section 3.2: both sign-out actions are confirmed first).
///
/// Returns `true` only when the driver confirmed. The dialog itself carries
/// no logic; the caller owns the event.
Future<bool> confirmSignOut(BuildContext context, {required bool everywhere}) {
  final l10n = context.l10n;
  final confirmKey = everywhere
      ? const Key('confirmSignOutEverywhere')
      : const Key('confirmSignOut');
  final cancelKey = everywhere
      ? const Key('cancelSignOutEverywhere')
      : const Key('cancelSignOut');

  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(
          everywhere
              ? l10n.signOutEverywhereConfirmTitle
              : l10n.signOutConfirmTitle,
        ),
        content: Text(
          everywhere
              ? l10n.signOutEverywhereConfirmBody
              : l10n.signOutConfirmBody,
        ),
        actions: [
          TextButton(
            key: cancelKey,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            key: confirmKey,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.signOutButton),
          ),
        ],
      );
    },
  ).then((confirmed) => confirmed ?? false);
}
