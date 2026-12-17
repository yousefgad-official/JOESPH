import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/task_item.dart';
import '../../domain/repositories/task_repository.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import 'task_editor_page.dart';

class TasksPage extends ConsumerWidget {
  const TasksPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final query = ref.watch(tasksQueryProvider);
    final tasksAsync = ref.watch(tasksProvider);
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final projectsById = {for (final project in projects) project.id: project};
    final locale = strings.locale.languageCode;
    final now = ref.watch(todayProvider);

    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              children: [
                for (final view in TaskView.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Space.s),
                    child: ChoiceChip(
                      label: Text(_viewLabel(strings, view)),
                      selected: query.view == view,
                      onSelected: (_) => ref
                          .read(tasksQueryProvider.notifier)
                          .set(query.copyWith(view: view)),
                    ),
                  ),
              ],
            ),
          ),
          if (projects.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Space.s),
                    child: FilterChip(
                      label: Text(strings.t('noProject')),
                      selected: query.projectId == null,
                      onSelected: (_) => ref
                          .read(tasksQueryProvider.notifier)
                          .set(query.copyWith(clearProject: true)),
                    ),
                  ),
                  for (final project in projects)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: Space.s),
                      child: FilterChip(
                        label: Text(project.name),
                        selected: query.projectId == project.id,
                        onSelected: (_) => ref
                            .read(tasksQueryProvider.notifier)
                            .set(query.copyWith(projectId: project.id)),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Space.m),
          Expanded(
            child: tasksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: strings.t('error'),
                body: strings.t('retry'),
                action: FilledButton(
                  onPressed: () => ref.invalidate(tasksProvider),
                  child: Text(strings.t('retry')),
                ),
              ),
              data: (tasks) {
                if (tasks.isEmpty) {
                  return EmptyState(
                    icon: Icons.checklist_rtl,
                    title: strings.t('emptyTasks'),
                    body: strings.t('emptyTasksHint'),
                    action: FilledButton.icon(
                      onPressed: () => openTaskEditor(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(strings.t('newTask')),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    final project = task.projectId == null
                        ? null
                        : projectsById[task.projectId];
                    final overdue = task.isOverdue(now);
                    return SectionCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.m,
                        vertical: Space.s,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: task.isDone
                                ? strings.t('reopen')
                                : strings.t('markDone'),
                            onPressed: () async {
                              await ref
                                  .read(taskRepositoryProvider)
                                  .setStatus(
                                    task.id,
                                    task.isDone
                                        ? TaskStatus.open
                                        : TaskStatus.done,
                                  );
                            },
                            icon: Icon(
                              task.isDone
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: task.isDone
                                  ? context.colors.success
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => openTaskEditor(context, task: task),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      decoration: task.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: task.isDone
                                          ? theme.colorScheme.onSurfaceVariant
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      if (task.dueAt != null) ...[
                                        Icon(
                                          Icons.event_outlined,
                                          size: 12,
                                          color: overdue
                                              ? context.colors.danger
                                              : theme.colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          Dates.dayMonth(task.dueAt!, locale),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                fontSize: 10.5,
                                                color: overdue
                                                    ? context.colors.danger
                                                    : theme.colorScheme
                                                          .onSurfaceVariant,
                                              ),
                                        ),
                                        const SizedBox(width: Space.s),
                                      ],
                                      if (project != null)
                                        Text(
                                          project.name,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                fontSize: 10.5,
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (task.priority == TaskPriority.high)
                            Icon(
                              Icons.flag,
                              size: 15,
                              color: context.colors.danger,
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      );

    if (embedded) {
      return Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: () => openTaskEditor(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(strings.t('newTask')),
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(child: body),
        ],
      );
    }

    return PageScaffold(
      title: strings.t('notesTasks'),
      subtitle: strings.t('allOpen'),
      actions: [
        FilledButton.icon(
          onPressed: () => openTaskEditor(context),
          icon: const Icon(Icons.add, size: 18),
          label: Text(strings.t('newTask')),
        ),
      ],
      child: body,
    );
  }

  String _viewLabel(AppStrings strings, TaskView view) => switch (view) {
    TaskView.today => strings.t('today'),
    TaskView.upcoming => strings.t('upcoming'),
    TaskView.overdue => strings.t('overdue'),
    TaskView.all => strings.t('allOpen'),
    TaskView.completed => strings.t('completed'),
  };
}

/// Confirmation used after a task is saved or completed.
void confirmTask(BuildContext context, String message) =>
    showToast(context, message);
