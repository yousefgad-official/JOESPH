import 'package:material_ui/material_ui.dart';

/// The one look a destructive confirm uses.
///
/// Deleting is the only action in the app that cannot be undone from inside it,
/// so the button that does it carries the error colour instead of the gold the
/// ordinary primary button has. The two never look alike.
ButtonStyle destructiveButtonStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: scheme.error,
    foregroundColor: scheme.onError,
  );
}

/// The text colour for a destructive row inside a menu.
Color destructiveTextColor(BuildContext context) =>
    Theme.of(context).colorScheme.error;
