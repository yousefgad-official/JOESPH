import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../common/confirm_delete.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/note.dart';
import '../common/dialog_utils.dart';
import 'notes_page.dart';

/// The note editor autosaves half a second after typing stops, and again when
/// the screen closes, so nothing is ever lost by forgetting to press save.
class NoteEditorPage extends ConsumerStatefulWidget {
  const NoteEditorPage({super.key, this.note, this.initialFolderId});

  final Note? note;
  final String? initialFolderId;

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late final String _id;
  Timer? _debounce;
  late bool _pinned;
  late bool _favorite;
  late bool _archived;
  late DateTime _createdAt;
  String? _folderId;
  late List<String> _tags;

  /// Set the moment the note is deleted for good. The editor autosaves on a
  /// debounce, and that save is an upsert: without this, a write that lands
  /// after the delete puts the note straight back.
  bool _deleted = false;

  /// Whether the last autosave has landed. The editor saves by itself, so
  /// without a mark a user who is used to a save button walks away unsure.
  /// It is a quiet line in the bar, not a button: nothing to press.
  bool _saved = false;

  bool get _isTrashed => widget.note?.isTrashed ?? false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _id = note?.id ?? const Uuid().v4();
    _titleController = TextEditingController(text: note?.title ?? '');
    _bodyController = TextEditingController(text: note?.body ?? '');
    _pinned = note?.pinned ?? false;
    _favorite = note?.favorite ?? false;
    _archived = note?.archived ?? false;
    _createdAt = note?.createdAt ?? DateTime.now();
    _folderId = note?.folderId ?? widget.initialFolderId;
    _tags = List<String>.from(note?.tags ?? const <String>[]);

    _titleController.addListener(_scheduleSave);
    _bodyController.addListener(_scheduleSave);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleController.removeListener(_scheduleSave);
    _bodyController.removeListener(_scheduleSave);
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _debounce?.cancel();
    // Typing again means the note on disk is behind the note on screen.
    if (_saved) setState(() => _saved = false);
    _debounce = Timer(const Duration(milliseconds: 500), _save);
  }

  Future<void> _save() async {
    if (_deleted) return;
    if (_titleController.text.trim().isEmpty &&
        _bodyController.text.trim().isEmpty) {
      return;
    }
    await ref
        .read(noteRepositoryProvider)
        .save(
          Note(
            id: _id,
            title: _titleController.text.trim(),
            body: _bodyController.text,
            folderId: _folderId,
            tags: _tags,
            pinned: _pinned,
            favorite: _favorite,
            archived: _archived,
            deletedAt: widget.note?.deletedAt,
            createdAt: _createdAt,
            updatedAt: DateTime.now(),
          ),
        );
    if (mounted && !_saved) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final folders = ref.watch(foldersProvider).value ?? const <Folder>[];

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) _save();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _titleController.text.trim().isEmpty
                ? strings.t('newNote')
                : _titleController.text.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            // The note saves itself, so the bar says when the last save landed.
            // It is a mark, not a control: nothing to press, and it goes away
            // the moment the user types again.
            if (_saved)
              Center(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.s),
                  child: Text(
                    strings.t('noteSavedShort'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            IconButton(
              tooltip: _pinned ? strings.t('unpin') : strings.t('pin'),
              onPressed: () {
                setState(() => _pinned = !_pinned);
                _save();
              },
              icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
            ),
            IconButton(
              tooltip: strings.t('favorites'),
              onPressed: () {
                setState(() => _favorite = !_favorite);
                _save();
              },
              icon: Icon(_favorite ? Icons.star : Icons.star_border),
            ),
            PopupMenuButton<String>(
              onSelected: (value) async {
                switch (value) {
                  case 'archive':
                    setState(() => _archived = !_archived);
                    await _save();
                  case 'trash':
                    await ref.read(noteRepositoryProvider).moveToTrash(_id);
                    if (context.mounted) Navigator.of(context).pop();
                  case 'restore':
                    await ref.read(noteRepositoryProvider).restore(_id);
                    if (context.mounted) Navigator.of(context).pop();
                  case 'delete':
                    // The menu says permanent, so it asks first: a word that
                    // promises no way back has to keep that promise.
                    if (!await confirmDelete(
                      context,
                      what: _titleController.text.trim(),
                    )) {
                      return;
                    }
                    // Stop the autosave before the row goes: it is an upsert,
                    // so a write that lands afterwards brings the note back.
                    _deleted = true;
                    _debounce?.cancel();
                    await ref
                        .read(noteRepositoryProvider)
                        .deletePermanently(_id);
                    if (context.mounted) Navigator.of(context).pop();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'archive',
                  child: Text(
                    _archived ? strings.t('restore') : strings.t('archive'),
                  ),
                ),
                if (_isTrashed) ...[
                  PopupMenuItem(
                    value: 'restore',
                    child: Text(strings.t('restore')),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(strings.t('deleteForever')),
                  ),
                ] else
                  PopupMenuItem(
                    value: 'trash',
                    child: Text(strings.t('trash')),
                  ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.all(Space.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        hintText: strings.t('noteTitle'),
                        border: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const Divider(),
                    Expanded(
                      child: TextField(
                        controller: _bodyController,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        style: theme.textTheme.bodyLarge?.copyWith(height: 1.7),
                        decoration: InputDecoration(
                          hintText: strings.t('noteBody'),
                          border: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            initialValue: _folderId,
                            isDense: true,
                            decoration: InputDecoration(
                              labelText: strings.t('folders'),
                              prefixIcon: const Icon(
                                Icons.folder_outlined,
                                size: 18,
                              ),
                            ),
                            items: [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text(strings.t('noFolder')),
                              ),
                              for (final folder in folders)
                                DropdownMenuItem<String?>(
                                  value: folder.id,
                                  child: Text(folder.name),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() => _folderId = value);
                              _save();
                            },
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        IconButton.filledTonal(
                          tooltip: strings.t('newFolder'),
                          onPressed: () async {
                            final folder = await promptForFolder(
                              context,
                              ref,
                              strings,
                            );
                            if (folder == null || !context.mounted) return;
                            setState(() => _folderId = folder.id);
                            await _save();
                          },
                          icon: const Icon(Icons.create_new_folder_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.m),
                    Wrap(
                      spacing: Space.s,
                      runSpacing: Space.s,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final tag in _tags)
                          InputChip(
                            label: Text(tag),
                            onDeleted: () {
                              setState(() => _tags.remove(tag));
                              _save();
                            },
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 15),
                          label: Text(strings.t('addTag')),
                          onPressed: _promptForTag,
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.m),
                    Row(
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 13,
                          color: context.colors.success,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            strings.t(L.privacyNote),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _promptForTag() async {
    final strings = context.strings;
    final controller = TextEditingController();
    final tag = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t('addTag')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: strings.t('tags')),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(strings.t('add')),
          ),
        ],
      ),
    );
    // Not dispose(): the dialog is still animating out and its field still
    // holds the controller.
    releaseControllers([controller]);
    if (tag == null || tag.trim().isEmpty) return;
    setState(() => _tags.add(tag.trim()));
    await _save();
  }
}
