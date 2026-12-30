import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/lock/biometric.dart';
import '../../core/lock/pin_lock.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../common/dialog_utils.dart';
import '../lock/lock_gate.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import '../../design/design.dart';
import '../../design/equal_row.dart';
import '../common/async_view.dart';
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
        builder: (_) => NoteEditorPage(initialFolderId: query.folderId),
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
    final tags = ref.watch(noteTagsProvider).value ?? const <String>[];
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
                    tooltip: context.strings.t('close'),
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
        const SizedBox(height: Space.xs),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(Icons.view_list, size: 18),
                tooltip: strings.t('listView'),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(Icons.grid_view, size: 18),
                tooltip: strings.t('gridView'),
              ),
            ],
            selected: {query.grid},
            onSelectionChanged: (value) => ref
                .read(notesQueryProvider.notifier)
                .set(query.copyWith(grid: value.first)),
          ),
        ),
        const SizedBox(height: Space.s),
        // One line of equal chips: the owner's rule for every filter group in
        // the app, and the reason a long label no longer makes its chip wider
        // than the rest.
        EqualRow(
          children: [
            for (final view in NoteView.values)
              EqualChip(
                label: _viewLabel(strings, view),
                selected: query.view == view,
                onTap: () => ref
                    .read(notesQueryProvider.notifier)
                    .set(query.copyWith(view: view)),
              ),
          ],
        ),
        // The tags the notes actually carry, so the row never offers an empty
        // filter. Tapping the chosen one again clears it.
        if (tags.isNotEmpty) ...[
          const SizedBox(height: Space.s),
          EqualRow(
            scrollIfNeeded: true,
            children: [
              for (final tag in tags.take(12))
                EqualChip(
                  label: tag,
                  selected: query.tag == tag,
                  onTap: () => ref
                      .read(notesQueryProvider.notifier)
                      .set(
                        query.tag == tag
                            ? query.copyWith(clearTag: true)
                            : query.copyWith(tag: tag),
                      ),
                ),
            ],
          ),
        ],
        if (folders.isNotEmpty) ...[
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.xs,
            children: [
              AppChip(
                label: strings.t('allNotes'),
                selected: query.folderId == null,
                onTap: () => ref
                    .read(notesQueryProvider.notifier)
                    .set(query.copyWith(clearFolder: true)),
              ),
              for (final folder in folders)
                AppChip(
                  label: folder.name,
                  selected: query.folderId == folder.id,
                  onTap: () => ref
                      .read(notesQueryProvider.notifier)
                      .set(query.copyWith(folderId: folder.id)),
                ),
            ],
          ),
        ],
        const SizedBox(height: Space.m),
        Expanded(
          child: notesAsync.when(
            loading: () => const LoadingView(),
            error: (error, _) =>
                LoadErrorView(onRetry: () => ref.invalidate(notesProvider)),
            data: (notes) {
              if (notes.isEmpty) {
                return AppEmptyState(
                  icon: Icons.edit_note_outlined,
                  title: strings.t('emptyNotes'),
                  message: strings.t('emptyNotesHint'),
                  // The compact action row above already offers the button
                  // when the page is embedded; one offer is enough.
                  actionLabel: widget.embedded ? null : strings.t('newNote'),
                  onAction: widget.embedded ? null : addNote,
                );
              }
              if (query.grid) {
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: Space.s,
                    crossAxisSpacing: Space.s,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: notes.length,
                  itemBuilder: (context, index) => _NoteCard(
                    note: notes[index],
                    locale: locale,
                    onTap: () => openNote(context, notes[index]),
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
                    tint: noteColor(context, note.colorHex),
                    onTap: () => openNote(context, note),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((note.coverPath ?? '').isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(note.coverPath!),
                              height: 96,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                          const SizedBox(height: Space.s),
                        ],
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
                                            ?.copyWith(fontSize: 11),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              Dates.dayMonth(note.updatedAt, locale),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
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
    NoteView.trash => strings.t(L.trashShort),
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
  // Not dispose(): the dialog is still animating out and its field still holds
  // the controller, so disposing here is a controller used after disposal.
  releaseControllers([controller]);
  if (name == null || name.trim().isEmpty) return null;
  final folder = Folder(
    id: const Uuid().v4(),
    name: name.trim(),
    createdAt: DateTime.now(),
  );
  await ref.read(noteRepositoryProvider).saveFolder(folder);
  return folder;
}

/// Opens a note, asking for its PIN first when it carries one.
///
/// The lock is on the note, not on the app: a note the user put a PIN on stays
/// shut even when the phone is already unlocked.
Future<void> openNote(BuildContext context, Note note) async {
  if (!note.isLocked) {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => NoteEditorPage(note: note)));
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _NoteLockPage(
        note: note,
        lock: PinLock(hash: note.lockHash!, salt: note.lockSalt!),
      ),
    ),
  );
}

/// The screen a locked note opens: its own PIN, then the note. The fingerprint
/// is the second door, and the PIN is always the way back in.
class _NoteLockPage extends StatefulWidget {
  const _NoteLockPage({required this.note, required this.lock});

  final Note note;
  final PinLock lock;

  @override
  State<_NoteLockPage> createState() => _NoteLockPageState();
}

class _NoteLockPageState extends State<_NoteLockPage> {
  late final Future<bool> _biometric = Biometric.isAvailable();

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          note.title.trim().isEmpty ? context.strings.t('newNote') : note.title,
        ),
      ),
      body: FutureBuilder<bool>(
        future: _biometric,
        builder: (context, snapshot) => LockScreen(
          lock: widget.lock,
          biometricEnabled: snapshot.data ?? false,
          authenticate: (reason) => Biometric.authenticate(reason),
          onUnlocked: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => NoteEditorPage(note: note)),
          ),
        ),
      ),
    );
  }
}

/// The colour the user gave a note, or nothing when they gave it none.
Color? noteColor(BuildContext context, String? hex) {
  if (hex == null || hex.isEmpty) return null;
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  if (value == null) return null;
  final base = Color(0xFF000000 | value);
  // A tint, not a paint: the note's words stay the page's own colour, and the
  // card reads as coloured without shouting.
  return Color.alphaBlend(
    base.withValues(alpha: 0.18),
    Theme.of(context).colorScheme.surface,
  );
}

/// One note as a square card, for the grid the user can switch to.
class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.locale,
    required this.onTap,
  });

  final Note note;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    return SectionCard(
      padding: const EdgeInsets.all(Space.m),
      onTap: onTap,
      tint: noteColor(context, note.colorHex),
      expand: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (note.pinned)
                Icon(
                  Icons.push_pin,
                  size: 13,
                  color: theme.colorScheme.secondary,
                ),
              Expanded(
                child: Text(
                  note.title.isEmpty ? strings.t('newNote') : note.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              note.preview,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  Dates.dayMonth(note.updatedAt, locale),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (note.favorite)
                Icon(Icons.star, size: 13, color: theme.colorScheme.secondary),
            ],
          ),
        ],
      ),
    );
  }
}
