import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import 'destructive.dart';

/// Shows the app's shared destructive-action confirmation dialog.
Future<bool> confirmDestructiveAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(context.strings.t(L.cancel)),
        ),
        FilledButton(
          style: destructiveButtonStyle(dialogContext),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Asks before something is deleted for good, and names what is going.
///
/// A dialog that only asks "are you sure?" makes the user read the same
/// question twice and answer from memory. Naming the row lets them see the
/// mistake while the thing still exists: the difference between "delete?" and
/// "delete the goal «laptop»?" is the goal's name on the screen.
Future<bool> confirmDelete(BuildContext context, {required String what}) {
  final strings = context.strings;
  return confirmDestructiveAction(
    context,
    title: '${strings.t(L.deleteConfirmTitle)} · «$what»',
    body: strings.t(L.deleteConfirmBody),
    confirmLabel: strings.t(L.delete),
  );
}
