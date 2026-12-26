import 'package:material_ui/material_ui.dart';

import '../core/l10n/app_strings.dart';
import '../core/l10n/keys.dart';
import 'app_button.dart';

/// Marks a section that is not one of the four tabs, so its header can offer a
/// way back to Home. The shell provides it once; every page picks it up
/// without threading a callback through ten constructors.
class SectionBack extends InheritedWidget {
  const SectionBack({super.key, required this.onBack, required super.child});

  final VoidCallback onBack;

  static VoidCallback? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SectionBack>()?.onBack;

  @override
  bool updateShouldNotify(SectionBack oldWidget) => onBack != oldWidget.onBack;
}

/// Back points the way the interface reads: right in Arabic, left in English.
/// Icons.arrow_back does not flip on its own.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      // 44, not the button's 48 default: the header keeps its height, and the
      // tap target is still over the 44 a thumb needs.
      size: 44,
      icon: Directionality.of(context) == TextDirection.rtl
          ? Icons.arrow_forward
          : Icons.arrow_back,
      tone: AppIconButtonTone.surface,
      tooltip: context.strings.t(L.back),
      onPressed: onPressed,
    );
  }
}
