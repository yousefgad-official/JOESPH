import 'package:material_ui/material_ui.dart';

import '../../app/sections.dart';
import '../../core/l10n/app_strings.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';

/// An honest placeholder: the section exists in the navigation, the screen says
/// which phase finishes it, and it invents nothing.
class UpcomingPage extends StatelessWidget {
  const UpcomingPage({super.key, required this.section});

  final AppSection section;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return PageScaffold(
      title: strings.t(section.labelKey),
      child: Center(
        child: SectionCard(
          child: EmptyState(
            icon: section.icon,
            title: strings.t(section.labelKey),
            body: strings.t('upcomingBody'),
            action: Chip(
              avatar: Icon(section.icon, size: 16),
              label: Text('${strings.t('comingInPhase')} ${section.phase}'),
            ),
          ),
        ),
      ),
    );
  }
}
