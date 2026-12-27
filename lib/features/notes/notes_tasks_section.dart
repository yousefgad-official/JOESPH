import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';
import '../common/page_scaffold.dart';
import '../tasks/habits_tab.dart';
import 'notes_page.dart';

/// The notes and habits section: the tasks have a page of their own now, and a
/// second copy of them here was one more place to keep in step.
class NotesTasksSection extends StatefulWidget {
  const NotesTasksSection({super.key});

  @override
  State<NotesTasksSection> createState() => _NotesTasksSectionState();
}

class _NotesTasksSectionState extends State<NotesTasksSection>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return PageScaffold(
      title: strings.t('notesTasks'),
      // The board is a screen of its own: one column per status, drag a card to
      // move it. It lost its only way in when the shell was rebuilt, so the way
      // in sits back in the header. The wide button is kept here, not the bare
      // icon the tasks screen carries: below 620 wide PageScaffold already puts
      // every action on its own row, so the row costs the same either way, and
      // a button fills it while a lone icon looks like a mistake.
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => AppSegmentedTabs(
              expanded: true,
              index: _controller.index,
              onChanged: (i) => _controller.animateTo(i),
              items: [strings.t('allNotes'), strings.t('habitsTab')],
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(
            child: TabBarView(
              controller: _controller,
              children: const [NotesPage(embedded: true), HabitsTab()],
            ),
          ),
        ],
      ),
    );
  }
}
