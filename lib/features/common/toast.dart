import 'package:material_ui/material_ui.dart';

/// One confirmation style for the whole app: a small pill that floats above the
/// navigation, never a full-width bar covering the content, and it goes away on
/// its own after two seconds.
void showToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, textAlign: TextAlign.center),
      behavior: SnackBarBehavior.floating,
      width: 320,
      duration: const Duration(seconds: 2),
      elevation: 3,
    ),
  );
}
