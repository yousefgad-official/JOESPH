import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../common/page_scaffold.dart';
import 'agent_tabs.dart';

/// The agent's permissions and its control surface, on a screen of their own.
///
/// The settings row used to switch the shell to the assistant section, which
/// put the chat in front of the user instead of the permissions they asked
/// for: the assistant has its own place on the bar, and this is the settings
/// door to what it is allowed to know.
class AgentPermissionsPage extends StatelessWidget {
  const AgentPermissionsPage({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AgentPermissionsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return PageScaffold(
      title: strings.t(S.agentPermissions),
      leading: SectionBackButton(
        onBack: () => Navigator.of(context).maybePop(),
      ),
      child: const AgentPermissionsTab(),
    );
  }
}

/// The back control a pushed page draws in its header.
class SectionBackButton extends StatelessWidget {
  const SectionBackButton({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onBack,
      icon: const Icon(Icons.arrow_back),
    );
  }
}
