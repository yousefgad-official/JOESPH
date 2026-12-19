import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import 'destructive.dart';

/// Asks before something is deleted for good, and names what is going.
///
/// A dialog that only asks "are you sure?" makes the user read the same
/// question twice and answer from memory. Naming the row lets them see the
/// mistake while the thing still exists: the difference between "delete?" and
/// "delete the goal «laptop»?" is the goal's name on the screen.
Future<bool> confirmDelete(BuildContext context, {required String what}) async {
  final strings = context.strings;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('${strings.t(L.deleteConfirmTitle)} · «$what»'),
      content: Text(strings.t(L.deleteConfirmBody)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(strings.t(L.cancel)),
        ),
        FilledButton(
          style: destructiveButtonStyle(dialogContext),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(strings.t(L.delete)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
