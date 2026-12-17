import 'package:material_ui/material_ui.dart';

/// Releases the text controllers of a closed dialog.
///
/// Disposing them the moment `showDialog` returns is too early: the route is
/// still animating out and its fields are still listening, which throws
/// "A TextEditingController was used after being disposed" or the framework's
/// `_dependents.isEmpty` assertion on the next frame.
void releaseControllers(List<TextEditingController> controllers) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(seconds: 1), () {
      for (final controller in controllers) {
        controller.dispose();
      }
    });
  });
}
