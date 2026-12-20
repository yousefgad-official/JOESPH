import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_button.dart';
import '../../design/app_card.dart';
import '../../design/app_chip.dart';
import '../../design/app_dialog.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_states.dart';
import '../../design/app_text_field.dart';
import '../../domain/models/task_item.dart';
import '../../domain/repositories/task_repository.dart';
import 'task_board_page.dart';
import 'task_editor_page.dart';

/// The tasks screen.
///
/// Four filters, one list, one action. The filter writes to the same query the
/// repository reads, so "today" here and "today" anywhere else cannot disagree.
class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key, this.embedded = false, this.onOpenMore});

  final bool embedded;
  final VoidCallback? onOpenMore;

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final TextEditingController _search = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final now = ref.watch(todayProvider);
    final query = ref.watch(tasksQueryProvider);
    final tasksAsync = ref.watch(tasksProvider);
    final all = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final projectsById = {for (final p in projects) p.id: p};

    final openCount = all.where((t) => !t.isDone).length;
    final doneCount = all.where((t) => t.isDone).length;

    final tasks = (tasksAsync.value ?? const <TaskItem>[]).where((task) {
      if (!_searching || _search.text.trim().isEmpty) return true;
      return task.title.toLowerCase().contains(
        _search.text.trim().toLowerCase(),
      );
    }).toList();

    final header = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t(S.tasksTitle), style: text.headlineMedium),
              const SizedBox(height: 2),
              Text(
                // The full forms ("٤ مهام مفتوحة · مهمتان مكتملتان") wrap
                // this one-line header at 393 and push the page down, so the
                // header keeps the compact count and the plural helper is
                // used where the noun fits: the dashboard's accounts line.
                '${Numerals.count(openCount, isArabic: ar)} ${s.t(S.tasksOpen)}'
                ' · '
                '${Numerals.count(doneCount, isArabic: ar)} ${s.t(S.tasksCompleted)}',
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
        // The board is reachable from here too: the tasks screen is a section
        // of its own, not only a tab inside notes.
        if (!widget.embedded)
          AppIconButton(
            icon: Icons.view_kanban_outlined,
            tone: AppIconButtonTone.surface,
            tooltip: s.t(L.taskBoard),
            onPressed: () => TaskBoardPage.open(context),
          ),
        AppIconButton(
          icon: _searching ? Icons.close_rounded : Icons.search_rounded,
          tone: AppIconButtonTone.surface,
          tooltip: s.t(S.tasksSearch),
          onPressed: () => setState(() {
            _searching = !_searching;
            if (!_searching) _search.clear();
          }),
        ),
        if (widget.onOpenMore != null) ...[
          const SizedBox(width: Space.s),
          AppIconButton(
            icon: Icons.grid_view_rounded,
            tone: AppIconButtonTone.surface,
            tooltip: s.t(S.moreTitle),
            onPressed: widget.onOpenMore,
          ),
        ],
      ],
    );

    final body = <Widget>[
      // A Wrap, not a row that scrolls sideways. At the system text size 1.8
      // the four filters came to more than the width of a 393 screen, and the
      // row started at its first chip: «متأخرة» landed at x = -149 and «خلصت»
      // at -285, off the left edge in RTL, where they cannot be seen or tapped.
      // Wrapping puts every filter on screen at any text size; the cost is a
      // second line on the screens that need it.
      Wrap(
        // Centred once the text is large enough to wrap, so a second run reads
        // as part of the same set instead of one chip stranded on the edge. At
        // the normal size the four fit on one line and the run starts at the
        // leading edge, which is the layout the screen was designed with: the
        // four tasks goldens are unchanged by this commit.
        alignment: MediaQuery.textScalerOf(context).scale(1) >= 1.5
            ? WrapAlignment.center
            : WrapAlignment.start,
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          for (final view in const [
            TaskView.all,
            TaskView.today,
            TaskView.overdue,
            TaskView.completed,
          ])
            AppChip(
              label: _viewLabel(s, view),
              selected: query.view == view,
              onTap: () => ref
                  .read(tasksQueryProvider.notifier)
                  .set(query.copyWith(view: view)),
            ),
        ],
      ),
      if (_searching) ...[
        const SizedBox(height: Space.m),
        AppTextField(
          label: s.t(S.tasksSearch),
          hint: s.t(S.tasksSearchHint),
          controller: _search,
          autofocus: true,
          prefixIcon: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
      ],
      const SizedBox(height: Space.l),
      if (tasksAsync.isLoading && tasks.isEmpty)
        const AppListSkeleton(rows: 4)
      else if (tasksAsync.hasError)
        AppErrorState(
          title: s.t(L.loadFailed),
          message: s.t(L.loadFailedBody),
          onRetry: () => ref.invalidate(tasksProvider),
        )
      else if (tasks.isEmpty)
        _emptyState(context, query.view)
      else
        for (final task in tasks) ...[
          _TaskCard(
            task: task,
            projectName: task.projectId == null
                ? null
                : projectsById[task.projectId]?.name,
            now: now,
          ),
          const SizedBox(height: Space.s),
        ],
      const SizedBox(height: Space.m),
      AppButton(
        label: s.t(S.tasksNew),
        icon: Icons.add_rounded,
        expanded: true,
        onPressed: () => _openEditor(context),
      ),
    ];

    if (widget.embedded) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: Layout.screen),
        children: body,
      );
    }

    return AppPage(header: header, children: body);
  }

  Widget _emptyState(BuildContext context, TaskView view) {
    final s = context.strings;
    final isDone = view == TaskView.completed;
    final isSearch = _searching && _search.text.trim().isNotEmpty;
    if (isSearch) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: s.t(S.tasksNoResults),
        message: s.t(S.tasksNoResultsBody),
      );
    }
    return AppEmptyState(
      icon: isDone ? Icons.task_alt_rounded : Icons.checklist_rounded,
      title: s.t(isDone ? S.tasksEmptyDoneTitle : S.tasksEmptyTitle),
      message: s.t(isDone ? S.tasksEmptyDoneBody : S.tasksEmptyBody),
      actionLabel: isDone ? null : s.t(S.tasksNew),
      onAction: isDone ? null : () => _openEditor(context),
    );
  }

  void _openEditor(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const TaskEditorPage()));
  }

  String _viewLabel(AppStrings s, TaskView view) => switch (view) {
    TaskView.all => s.t(S.tasksFilterAll),
    TaskView.today => s.t(S.tasksFilterToday),
    TaskView.overdue => s.t(S.tasksFilterOverdue),
    TaskView.completed => s.t(S.tasksFilterDone),
    TaskView.upcoming => s.t(L.upcoming),
  };
}

class _TaskCard extends ConsumerWidget {
  const _TaskCard({
    required this.task,
    required this.projectName,
    required this.now,
  });

  final TaskItem task;
  final String? projectName;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final overdue = task.isOverdue(now);

    final subtitleParts = <String>[
      ?projectName,
      if (task.dueAt != null)
        overdue
            ? s.t(S.tasksOverdue)
            : task.isDueOn(now)
            ? s.t(S.tasksDueToday)
            : Dates.dayMonth(task.dueAt!, s.locale.languageCode),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.l,
        vertical: Space.m,
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => TaskEditorPage(task: task)),
      ),
      child: Row(
        children: [
          AppCheckCircle(
            checked: task.isDone,
            semanticLabel: task.title,
            onChanged: (value) async {
              await ref
                  .read(taskRepositoryProvider)
                  .setStatus(
                    task.id,
                    value ? TaskStatus.done : TaskStatus.open,
                  );
              if (!context.mounted) return;
              if (value) {
                showAppToast(context, s.t(S.tasksMarkedDone));
              }
            },
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                    color: task.isDone ? c.textTertiary : c.textPrimary,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    Numerals.of(subtitleParts.join(' · '), isArabic: ar),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: overdue ? c.danger : c.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          if (task.priority == TaskPriority.high && !task.isDone)
            AppBadge(
              label: s.t(S.tasksPriorityHigh),
              tone: AppChipTone.accent,
              dot: true,
            ),
          if (task.priority == TaskPriority.low && !task.isDone)
            AppBadge(label: s.t(S.tasksPriorityLow), tone: AppChipTone.neutral),
        ],
      ),
    );
  }
}
