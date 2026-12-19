import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../common/confirm_delete.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/task_item.dart';
import '../common/toast.dart';
import '../notes/notes_page.dart' show promptForFolder;

Future<void> openTaskEditor(BuildContext context, {TaskItem? task}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => TaskEditorPage(task: task)),
  );
}

class TaskEditorPage extends ConsumerStatefulWidget {
  const TaskEditorPage({super.key, this.task});

  final TaskItem? task;

  @override
  ConsumerState<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends ConsumerState<TaskEditorPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late TaskPriority _priority;
  late TaskStatus _status;
  DateTime? _dueAt;
  String? _projectId;
  bool _titleMissing = false;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title ?? '');
    _notesController = TextEditingController(text: task?.notes ?? '');
    _priority = task?.priority ?? TaskPriority.normal;
    _status = task?.status ?? TaskStatus.open;
    _dueAt = task?.dueAt;
    _projectId = task?.projectId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final locale = strings.locale.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.task == null ? strings.t('newTask') : strings.t('edit'),
        ),
        actions: [
          if (widget.task != null)
            IconButton(
              tooltip: strings.t('delete'),
              onPressed: () async {
                final task = widget.task!;
                if (!await confirmDelete(context, what: task.title)) return;
                await ref.read(taskRepositoryProvider).delete(task.id);
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.delete_outline),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s,
              vertical: Space.s,
            ),
            child: FilledButton(
              onPressed: _save,
              child: Text(strings.t('save')),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              child: ListView(
                padding: const EdgeInsets.all(Space.l),
                children: [
                  TextFormField(
                    controller: _titleController,
                    autofocus: widget.task == null,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: strings.t('taskTitle'),
                      prefixIcon: const Icon(Icons.checklist_rtl),
                      errorText: _titleMissing
                          ? strings.t('required')
                          : null,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  DropdownButtonFormField<TaskPriority>(
                    initialValue: _priority,
                    decoration: InputDecoration(
                      labelText: strings.t('priority'),
                      prefixIcon: const Icon(Icons.flag_outlined),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: TaskPriority.low,
                        child: Text(strings.t('priorityLow')),
                      ),
                      DropdownMenuItem(
                        value: TaskPriority.normal,
                        child: Text(strings.t('priorityNormal')),
                      ),
                      DropdownMenuItem(
                        value: TaskPriority.high,
                        child: Text(strings.t('priorityHigh')),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _priority = value);
                    },
                  ),
                  const SizedBox(height: Space.l),
                  InkWell(
                    onTap: _pickDueDate,
                    borderRadius: Radii.cardBorder,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: strings.t('dueDate'),
                        prefixIcon: const Icon(Icons.event_outlined),
                        suffixIcon: _dueAt == null
                            ? null
                            : IconButton(
                                tooltip: strings.t('noDue'),
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () => setState(() => _dueAt = null),
                              ),
                      ),
                      child: Text(
                        _dueAt == null
                            ? strings.t('noDue')
                            : Dates.fullDate(_dueAt!, locale),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _projectId,
                          decoration: InputDecoration(
                            labelText: strings.t('project'),
                            prefixIcon: const Icon(Icons.folder_outlined),
                          ),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(strings.t('noProject')),
                            ),
                            for (final project in projects)
                              DropdownMenuItem<String?>(
                                value: project.id,
                                child: Text(project.name),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _projectId = value),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      IconButton.filledTonal(
                        tooltip: strings.t('newProject'),
                        onPressed: () async {
                          final folder = await promptForFolder(
                            context,
                            ref,
                            strings,
                          );
                          if (folder == null) return;
                          final project = Project(
                            id: folder.id,
                            name: folder.name,
                            colorHex: '#2857EC',
                            createdAt: folder.createdAt,
                          );
                          await ref
                              .read(taskRepositoryProvider)
                              .saveProject(project);
                          setState(() => _projectId = project.id);
                        },
                        icon: const Icon(Icons.create_new_folder_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText:
                          '${strings.t('note')} (${strings.t('optional')})',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      Text(
                        strings.t('completed'),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const Spacer(),
                      Switch(
                        value: _status == TaskStatus.done,
                        onChanged: (value) => setState(
                          () => _status = value
                              ? TaskStatus.done
                              : TaskStatus.open,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() => _dueAt = picked);
  }

  Future<void> _save() async {
    final strings = context.strings;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _titleMissing = true);
      return;
    }
    final now = DateTime.now();
    final existing = widget.task;
    final task = TaskItem(
      id: existing?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      projectId: _projectId,
      parentId: existing?.parentId,
      priority: _priority,
      status: _status,
      dueAt: _dueAt,
      completedAt: _status == TaskStatus.done
          ? (existing?.completedAt ?? now)
          : null,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await ref.read(taskRepositoryProvider).save(task);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t('taskSaved'));
  }
}
