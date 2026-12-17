import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import 'note_editor_page.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key, this.embedded = false});

  /// When true the page renders inside the notes/tasks section and carries its
  /// own compact action row instead of the page header.
  final bool embedded;

  @override
  ConsumerState<NotesPage> createState() => NotesPageState();
}

class NotesPageState extends ConsumerState<NotesPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void addNote() {
    final query = ref.read(notesQueryProvider);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorPage(
          initialFolderId: query.folderId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final query = ref.watch(notesQueryProvider);
    final notesAsync = ref.watch(notesProvider);
    final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
    final locale = strings.locale.languageCode;

    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => ref
                .read(notesQueryProvider.notifier)
                .set(query.copyWith(search: value)),
            decoration: InputDecoration(
              hintText: strings.t('searchNotes'),
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              suffixIcon: query.search.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        ref
                            .read(notesQueryProvider.notifier)
                            .set(query.copyWith(search: ''));
                      },
                    ),
            ),
          ),
          const SizedBox(height: Space.s),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              children: [
                for (final view in NoteView.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Space.s),
                    child: ChoiceChip(
                      label: Text(_viewLabel(strings, view)),
                      selected: query.view == view,
                      onSelected: (_) => ref
                          .read(notesQueryProvider.notifier)
                          .set(query.copyWith(view: view)),
                    ),
                  ),
              ],
            ),
          ),
          if (folders.isNotEmpty) ...[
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
                      label: Text(strings.t('allNotes')),
                      selected: query.folderId == null,
                      onSelected: (_) => ref
                          .read(notesQueryProvider.notifier)
                          .set(query.copyWith(clearFolder: true)),
                    ),
                  ),
                  for (final folder in folders)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: Space.s),
                      child: FilterChip(
                        label: Text(folder.name),
                        selected: query.folderId == folder.id,
                        onSelected: (_) => ref
                            .read(notesQueryProvider.notifier)
                            .set(query.copyWith(folderId: folder.id)),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Space.m),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: strings.t('error'),
                body: strings.t('retry'),
                action: FilledButton(
                  onPressed: () => ref.invalidate(notesProvider),
                  child: Text(strings.t('retry')),
                ),
              ),
              data: (notes) {
                if (notes.isEmpty) {
                  return EmptyState(
                    icon: Icons.edit_note_outlined,
                    title: strings.t('emptyNotes'),
                    body: strings.t('emptyNotesHint'),
                    action: FilledButton.icon(
                      onPressed: addNote,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(strings.t('newNote')),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
                  itemCount: notes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return SectionCard(
                      padding: const EdgeInsets.all(Space.m),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NoteEditorPage(note: note),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (note.pinned)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 4,
                                  ),
                                  child: Icon(
                                    Icons.push_pin,
                                    size: 14,
                                    color: theme.colorScheme.secondary,
                                  ),
                                ),
                              Expanded(
                                child: Text(
                                  note.title.isEmpty
                                      ? strings.t('newNote')
                                      : note.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (note.favorite)
                                Icon(
                                  Icons.star,
                                  size: 15,
                                  color: theme.colorScheme.secondary,
                                ),
                            ],
                          ),
                          if (note.preview.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              note.preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.5,
                              ),
                            ),
                          ],
                          const SizedBox(height: Space.s),
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    for (final tag in note.tags)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.secondary
                                              .withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          tag,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(fontSize: 10.5),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                Dates.dayMonth(note.updatedAt, locale),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 10.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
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

    if (widget.embedded) {
      return Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: addNote,
              icon: const Icon(Icons.add, size: 18),
              label: Text(strings.t('newNote')),
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(child: body),
        ],
      );
    }

    return PageScaffold(
      title: strings.t('notesTasks'),
      actions: [
        FilledButton.icon(
          onPressed: addNote,
          icon: const Icon(Icons.add, size: 18),
          label: Text(strings.t('newNote')),
        ),
      ],
      child: body,
    );
  }

  String _viewLabel(AppStrings strings, NoteView view) => switch (view) {
    NoteView.active => strings.t('allNotes'),
    NoteView.favorites => strings.t('favorites'),
    NoteView.archived => strings.t('archived'),
    NoteView.trash => strings.t('trash'),
  };
}

/// Creates a folder from a small dialog. Used by the notes editor.
Future<Folder?> promptForFolder(
  BuildContext context,
  WidgetRef ref,
  AppStrings strings,
) async {
  final controller = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.t('newFolder')),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: strings.t('folderName')),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(strings.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          child: Text(strings.t('save')),
        ),
      ],
    ),
  );
  controller.dispose();
  if (name == null || name.trim().isEmpty) return null;
  final folder = Folder(
    id: const Uuid().v4(),
    name: name.trim(),
    createdAt: DateTime.now(),
  );
  await ref.read(noteRepositoryProvider).saveFolder(folder);
  return folder;
}
