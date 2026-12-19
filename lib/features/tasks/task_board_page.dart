import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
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
        child: TaskBoard(
          tasks: all,
          onMove: (task, status) =>
              ref.read(taskRepositoryProvider).setStatus(task.id, status),
          onOpen: (task) => openTaskEditor(context, task: task),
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

  static const columns = [TaskStatus.open, TaskStatus.done, TaskStatus.canceled];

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
                                isArabic: AppStrings.of(context).isArabic,
                              ),
                              textDirection: TextDirection.ltr,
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

  String _statusLabel(AppStrings strings, TaskStatus status) => switch (status) {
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
              Numerals.of(
                '${task.dueAt!.year}-'
                '${task.dueAt!.month.toString().padLeft(2, '0')}-'
                '${task.dueAt!.day.toString().padLeft(2, '0')}',
                isArabic: AppStrings.of(context).isArabic,
              ),
              textDirection: TextDirection.ltr,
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
