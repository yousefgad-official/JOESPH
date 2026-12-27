import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_chip.dart';
import '../../domain/models/task_item.dart';
import 'task_editor_page.dart';

/// The tasks as a board: one column per status, drag a card to move it.
class TaskBoardPage extends ConsumerWidget {
  const TaskBoardPage({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const TaskBoardPage()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final all = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
    return Scaffold(
      appBar: AppBar(title: Text(strings.t(L.taskBoard))),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            void move(TaskItem task, TaskStatus status) =>
                ref.read(taskRepositoryProvider).setStatus(task.id, status);
            void open(TaskItem task) => openTaskEditor(context, task: task);
            // A phone cannot hold three columns: it showed one and a slice of
            // the next, with a card stretched down the screen. On a phone the
            // board is a list with its numbers on top; the columns stay for a
            // screen wide enough to show them side by side.
            if (constraints.maxWidth < 620) {
              return PhoneTaskBoard(
                tasks: all,
                onMove: move,
                onOpen: open,
                today: ref.watch(todayProvider),
              );
            }
            return TaskBoard(tasks: all, onMove: move, onOpen: open);
          },
        ),
      ),
    );
  }
}

/// The board itself, with no providers, so it can be tested on its own.
class TaskBoard extends StatelessWidget {
  const TaskBoard({
    super.key,
    required this.tasks,
    required this.onMove,
    required this.onOpen,
  });

  final List<TaskItem> tasks;
  final void Function(TaskItem task, TaskStatus status) onMove;
  final void Function(TaskItem task) onOpen;

  static const columns = [
    TaskStatus.open,
    TaskStatus.done,
    TaskStatus.canceled,
  ];

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(Space.m),
      children: [
        for (final status in columns)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: Space.m),
            child: SizedBox(
              width: 280,
              child: DragTarget<TaskItem>(
                onAcceptWithDetails: (details) => onMove(details.data, status),
                builder: (context, candidate, rejected) {
                  final inColumn = [
                    for (final task in tasks)
                      if (task.status == status) task,
                  ];
                  return Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: Radii.cardBorder,
                      border: Border.all(
                        color: candidate.isEmpty
                            ? Colors.transparent
                            : theme.colorScheme.secondary,
                      ),
                    ),
                    padding: const EdgeInsets.all(Space.s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _statusLabel(strings, status),
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(width: Space.xs),
                            Text(
                              Numerals.count(
                                inColumn.length,
                                isArabic: strings.isArabic,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.s),
                        Expanded(
                          child: inColumn.isEmpty
                              ? Center(
                                  child: Text(
                                    strings.t(L.dashNothingYet),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: inColumn.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: Space.s),
                                  itemBuilder: (context, index) {
                                    final task = inColumn[index];
                                    return Draggable<TaskItem>(
                                      data: task,
                                      feedback: Material(
                                        color: Colors.transparent,
                                        child: SizedBox(
                                          width: 260,
                                          child: _Card(task: task),
                                        ),
                                      ),
                                      childWhenDragging: Opacity(
                                        opacity: 0.4,
                                        child: _Card(task: task),
                                      ),
                                      child: InkWell(
                                        onTap: () => onOpen(task),
                                        child: _Card(task: task),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  String _statusLabel(AppStrings strings, TaskStatus status) =>
      switch (status) {
        TaskStatus.open => strings.t(L.taskStatusOpen),
        TaskStatus.done => strings.t(L.taskStatusDone),
        TaskStatus.canceled => strings.t(L.taskStatusCanceled),
      };
}

class _Card extends StatelessWidget {
  const _Card({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Space.s),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: Radii.cardBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (task.dueAt != null) ...[
            const SizedBox(height: 4),
            Text(
              // A date a person reads, in the interface's own digits, not the
              // stored 2026-12-19.
              Dates.dayMonth(task.dueAt!, strings.locale.languageCode),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The board on a phone: the three counts in one row, then the tasks of the
/// status picked below them.
class PhoneTaskBoard extends StatefulWidget {
  const PhoneTaskBoard({
    super.key,
    required this.tasks,
    required this.onMove,
    required this.onOpen,
    required this.today,
  });

  final List<TaskItem> tasks;
  final void Function(TaskItem task, TaskStatus status) onMove;
  final void Function(TaskItem task) onOpen;
  final DateTime today;

  @override
  State<PhoneTaskBoard> createState() => _PhoneTaskBoardState();
}

class _PhoneTaskBoardState extends State<PhoneTaskBoard> {
  TaskStatus _shown = TaskStatus.open;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final startOfToday = Dates.startOfDay(widget.today);
    int countOf(TaskStatus status) =>
        widget.tasks.where((task) => task.status == status).length;
    final overdue = widget.tasks
        .where(
          (task) =>
              task.status == TaskStatus.open &&
              task.dueAt != null &&
              task.dueAt!.isBefore(startOfToday),
        )
        .length;
    final shown = [
      for (final task in widget.tasks)
        if (task.status == _shown) task,
    ];

    return ListView(
      padding: const EdgeInsets.all(Space.m),
      children: [
        Row(
          children: [
            Expanded(
              child: _Count(
                label: strings.t(L.taskStatusOpen),
                value: countOf(TaskStatus.open),
                tone: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: Space.s),
            Expanded(
              child: _Count(
                label: strings.t(L.taskStatusDone),
                value: countOf(TaskStatus.done),
                tone: context.colors.success,
              ),
            ),
            const SizedBox(width: Space.s),
            Expanded(
              child: _Count(
                label: strings.t(L.overdue),
                value: overdue,
                tone: context.colors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.xs,
          children: [
            for (final status in TaskBoard.columns)
              AppChip(
                label: switch (status) {
                  TaskStatus.open => strings.t(L.taskStatusOpen),
                  TaskStatus.done => strings.t(L.taskStatusDone),
                  TaskStatus.canceled => strings.t(L.taskStatusCanceled),
                },
                selected: _shown == status,
                onTap: () => setState(() => _shown = status),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xl),
            child: Center(
              child: Text(
                strings.t(L.dashNothingYet),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final task in shown) ...[
            InkWell(
              onTap: () => widget.onOpen(task),
              borderRadius: Radii.cardBorder,
              child: _Card(task: task),
            ),
            const SizedBox(height: Space.s),
          ],
      ],
    );
  }
}

/// One of the three numbers at the top of the board.
class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.tone});

  final String label;
  final int value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s,
        vertical: Space.m,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: Radii.cardBorder,
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        children: [
          Text(
            Numerals.count(value, isArabic: strings.isArabic),
            maxLines: 1,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: tone,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
