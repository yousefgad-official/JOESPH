import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../design/design.dart';
import '../common/page_scaffold.dart';
import '../tasks/habits_tab.dart';
import '../tasks/tasks_page.dart';
import 'notes_page.dart';

/// One section, two halves: notes and tasks share the notes and tasks entry.
class NotesTasksSection extends StatefulWidget {
  const NotesTasksSection({super.key});

  @override
  State<NotesTasksSection> createState() => _NotesTasksSectionState();
}

class _NotesTasksSectionState extends State<NotesTasksSection>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(length: 3, vsync: this);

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
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => AppSegmentedTabs(
              expanded: true,
              index: _controller.index,
              onChanged: (i) => _controller.animateTo(i),
              items: [
                strings.t('allNotes'),
                strings.t('allOpen'),
                strings.t('habitsTab'),
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(
            child: TabBarView(
              controller: _controller,
              children: const [
                NotesPage(embedded: true),
                TasksPage(embedded: true),
                HabitsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
