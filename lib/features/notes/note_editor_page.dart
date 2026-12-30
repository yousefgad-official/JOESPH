import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../common/confirm_delete.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/format/dates.dart';
import '../../core/format/numerals.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/lock/pin_lock.dart';
import '../../domain/models/note.dart';
import '../../domain/models/note_version.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/note_attachment.dart';
import '../common/dialog_utils.dart';
import '../common/toast.dart';
import 'note_export.dart';
import 'note_recorder_page.dart';
import 'note_sketch_page.dart';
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

  /// The note as the editor holds it. [bodyDelta] on disk is this document,
  /// and [_bodyController] keeps the plain text of the same words.
  late final QuillController _quill;
  final FocusNode _editorFocus = FocusNode();
  late final String _id;
  Timer? _debounce;
  late bool _pinned;
  late bool _favorite;
  late bool _archived;
  late DateTime _createdAt;
  String? _folderId;
  late List<String> _tags;
  String? _colorHex;
  DateTime? _reminderAt;
  String? _lockHash;
  String? _lockSalt;
  String? _coverPath;
  String? _lastSavedDelta;
  bool _finding = false;
  final TextEditingController _findController = TextEditingController();
  final TextEditingController _replaceController = TextEditingController();

  /// Set the moment the note is deleted for good. The editor autosaves on a
  /// debounce, and that save is an upsert: without this, a write that lands
  /// after the delete puts the note straight back.
  bool _deleted = false;

  /// Whether the last autosave has landed. The editor saves by itself, so
  /// without a mark a user who is used to a save button walks away unsure.
  /// It is a quiet line in the bar, not a button: nothing to press.
  bool _saved = false;

  bool get _isTrashed => widget.note?.isTrashed ?? false;

  /// Puts a PIN on the note, or takes it off. The PIN itself is never stored:
  /// only its salted hash, so a lost PIN means the note stays shut.
  Future<void> _setLock(bool lock) async {
    final strings = context.strings;
    final pin = TextEditingController();
    final again = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t(lock ? 'lockNote' : 'unlockNote')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pin,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: strings.t('notePin'),
                helperText: strings.t('notePinHint'),
              ),
            ),
            if (lock) ...[
              const SizedBox(height: Space.s),
              TextField(
                controller: again,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: strings.t('notePinAgain'),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final value = pin.text.trim();
              if (value.length < 4) return;
              if (lock && value != again.text.trim()) return;
              if (!lock && _lockHash != null && _lockSalt != null) {
                if (!PinLock(
                  hash: _lockHash!,
                  salt: _lockSalt!,
                ).matches(value)) {
                  return;
                }
              }
              Navigator.of(dialogContext).pop(true);
            },
            child: Text(strings.t('save')),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    if (lock) {
      final created = PinLock.create(pin.text.trim());
      setState(() {
        _lockHash = created.hash;
        _lockSalt = created.salt;
      });
    } else {
      setState(() {
        _lockHash = null;
        _lockSalt = null;
      });
    }
    await _save();
  }

  /// The earlier states of this note, newest first, with the words each one
  /// held. Tapping one puts it back after asking.
  Future<void> _showHistory() async {
    final strings = context.strings;
    await _save();
    final versions = await ref
        .read(noteRepositoryProvider)
        .watchVersions(_id)
        .first;
    if (!mounted) return;
    if (versions.isEmpty) {
      showToast(context, strings.t('noteHistoryEmpty'));
      return;
    }
    final chosen = await showModalBottomSheet<NoteVersion>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.6,
          ),
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.all(Space.m),
            itemCount: versions.length,
            separatorBuilder: (_, _) => const SizedBox(height: Space.xs),
            itemBuilder: (context, index) {
              final version = versions[index];
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(
                  version.title.isEmpty ? strings.t('newNote') : version.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${Dates.dayMonth(version.savedAt, strings.locale.languageCode)} · '
                  '${Dates.time(version.savedAt, strings.locale.languageCode)}\n'
                  '${version.preview}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                isThreeLine: true,
                onTap: () => Navigator.of(sheetContext).pop(version),
              );
            },
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t('noteHistoryRestore')),
        content: Text(strings.t('noteHistoryRestoreNote')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.t('noteHistoryRestore')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(noteRepositoryProvider).restoreVersion(_id, chosen);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorPage(
          note: Note(
            id: _id,
            title: chosen.title,
            body: chosen.body,
            bodyDelta: chosen.bodyDelta,
            colorHex: _colorHex,
            reminderAt: _reminderAt,
            coverPath: _coverPath,
            lockHash: _lockHash,
            lockSalt: _lockSalt,
            folderId: _folderId,
            tags: _tags,
            pinned: _pinned,
            favorite: _favorite,
            archived: _archived,
            createdAt: _createdAt,
            updatedAt: DateTime.now(),
          ),
        ),
      ),
    );
  }

  /// Writes the note as a file and hands it to the share sheet, so the user
  /// keeps it, prints it or sends it without the app being involved.
  Future<void> _export(NoteExportFormat format) async {
    final strings = context.strings;
    await _save();
    final note = Note(
      id: _id,
      title: _titleController.text.trim(),
      body: _bodyController.text.trim(),
      bodyDelta: jsonEncode(_quill.document.toDelta().toJson()),
      colorHex: _colorHex,
      reminderAt: _reminderAt,
      folderId: _folderId,
      tags: _tags,
      pinned: _pinned,
      favorite: _favorite,
      archived: _archived,
      createdAt: _createdAt,
      updatedAt: DateTime.now(),
    );
    final name = _fileName(note);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final File file;
      switch (format) {
        case NoteExportFormat.text:
          file = File('${directory.path}/$name.txt');
          await file.writeAsString(NoteExport.toText(note), flush: true);
        case NoteExportFormat.markdown:
          file = File('${directory.path}/$name.md');
          await file.writeAsString(NoteExport.toMarkdown(note), flush: true);
        case NoteExportFormat.pdf:
          file = File('${directory.path}/$name.pdf');
          await file.writeAsBytes(
            await NoteExport.toPdf(note, rtl: strings.isArabic),
            flush: true,
          );
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: format.mime)],
          subject: name,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t(S.actionFailed));
    }
  }

  /// A file name the user recognises, with the marks a file system refuses
  /// taken out.
  String _fileName(Note note) {
    final raw = note.title.trim().isEmpty
        ? note.preview.trim()
        : note.title.trim();
    final safe = raw.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
    final cut = safe.length > 40 ? safe.substring(0, 40) : safe;
    return cut.isEmpty ? 'note' : cut;
  }

  /// Asks for the day and the time of the reminder, then keeps it on the note.
  /// The calendar reads it from here, so there is nothing to keep in step.
  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _reminderAt ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderAt ?? now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _reminderAt = DateTime(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      );
    });
    await _save();
  }

  /// Replaces the next place the word appears, and says nothing when it does
  /// not appear: a toast for a miss would be noise on every keystroke.
  void _replaceNext() {
    final find = _findController.text;
    if (find.isEmpty) return;
    final text = _quill.document.toPlainText();
    final at = text.indexOf(find);
    if (at < 0) return;
    _quill.replaceText(
      at,
      find.length,
      _replaceController.text,
      TextSelection.collapsed(offset: at + _replaceController.text.length),
    );
    _save();
  }

  void _replaceEverywhere() {
    final find = _findController.text;
    if (find.isEmpty) return;
    final text = _quill.document.toPlainText();
    final matches = RegExp(RegExp.escape(find)).allMatches(text).toList();
    if (matches.isEmpty) return;
    // From the end backwards, so each replacement does not move the ones still
    // to come.
    for (final match in matches.reversed) {
      _quill.replaceText(
        match.start,
        match.end - match.start,
        _replaceController.text,
        TextSelection.collapsed(offset: match.start),
      );
    }
    _save();
    if (!mounted) return;
    showToast(
      context,
      '${Numerals.of('${matches.length}', isArabic: context.strings.isArabic)} ${context.strings.t('replacements')}',
    );
  }

  int get _wordCount {
    final text = _bodyController.text.trim();
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _id = note?.id ?? const Uuid().v4();
    _titleController = TextEditingController(text: note?.title ?? '');
    _bodyController = TextEditingController(text: note?.body ?? '');
    _quill = QuillController(
      document: _documentOf(note),
      selection: const TextSelection.collapsed(offset: 0),
    );
    _pinned = note?.pinned ?? false;
    _favorite = note?.favorite ?? false;
    _archived = note?.archived ?? false;
    _createdAt = note?.createdAt ?? DateTime.now();
    _folderId = note?.folderId ?? widget.initialFolderId;
    _tags = List<String>.from(note?.tags ?? const <String>[]);
    _colorHex = note?.colorHex;
    _reminderAt = note?.reminderAt;
    _coverPath = note?.coverPath;
    _lockHash = note?.lockHash;
    _lockSalt = note?.lockSalt;
    _lastSavedBody = note?.body.trim() ?? '';
    _lastSavedDelta = note?.bodyDelta;

    _titleController.addListener(_scheduleSave);
    _quill.addListener(_documentChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleController.removeListener(_scheduleSave);
    _quill.removeListener(_documentChanged);
    _titleController.dispose();
    _bodyController.dispose();
    _quill.dispose();
    _editorFocus.dispose();
    _findController.dispose();
    _replaceController.dispose();
    super.dispose();
  }

  /// The note's rich body, or its plain text for a note written before the
  /// editor was rich. A delta the app cannot read falls back to the words.
  static Document _documentOf(Note? note) {
    final delta = note?.bodyDelta;
    if (delta != null && delta.isNotEmpty) {
      try {
        final decoded = jsonDecode(delta);
        if (decoded is List) return Document.fromJson(decoded.cast<dynamic>());
      } catch (_) {
        // Fall through to the plain text: a note with unreadable formatting is
        // still a note.
      }
    }
    final document = Document();
    final text = note?.body ?? '';
    if (text.isNotEmpty) {
      document.insert(0, text);
    }
    return document;
  }

  /// The editor writes, the plain text follows, and the autosave is armed.
  void _documentChanged() {
    final plain = _quill.document.toPlainText();
    if (_bodyController.text != plain) _bodyController.text = plain;
    _scheduleSave();
    if (mounted) setState(() {});
  }

  void _scheduleSave() {
    _debounce?.cancel();
    // Typing again means the note on disk is behind the note on screen.
    if (_saved) setState(() => _saved = false);
    _debounce = Timer(const Duration(milliseconds: 500), _save);
  }

  /// The words this editor last wrote, so a version is kept only when the
  /// note actually changes.
  String _lastSavedBody = '';

  Future<void> _save() async {
    if (_deleted) return;
    if (_titleController.text.trim().isEmpty &&
        _bodyController.text.trim().isEmpty) {
      return;
    }
    final repository = ref.read(noteRepositoryProvider);
    final body = _bodyController.text.trim();
    if (_lastSavedBody.isNotEmpty && _lastSavedBody != body) {
      await repository.saveVersion(
        Note(
          id: _id,
          title: _titleController.text.trim(),
          body: _lastSavedBody,
          bodyDelta: _lastSavedDelta,
          createdAt: _createdAt,
          updatedAt: DateTime.now(),
        ),
      );
    }
    _lastSavedBody = body;
    _lastSavedDelta = jsonEncode(_quill.document.toDelta().toJson());
    await repository.save(
      Note(
        id: _id,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        bodyDelta: jsonEncode(_quill.document.toDelta().toJson()),
        folderId: _folderId,
        tags: _tags,
        colorHex: _colorHex,
        reminderAt: _reminderAt,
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
              tooltip: strings.t('findReplace'),
              onPressed: () => setState(() => _finding = !_finding),
              icon: Icon(
                Icons.find_replace,
                color: _finding ? context.colors.brand : null,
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
                  case 'lock':
                    await _setLock(true);
                  case 'unlock':
                    await _setLock(false);
                  case 'history':
                    await _showHistory();
                  case 'exportPdf':
                    await _export(NoteExportFormat.pdf);
                  case 'exportMarkdown':
                    await _export(NoteExportFormat.markdown);
                  case 'exportText':
                    await _export(NoteExportFormat.text);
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
                  value: 'exportPdf',
                  child: Text(strings.t('exportPdf')),
                ),
                PopupMenuItem(
                  value: 'exportMarkdown',
                  child: Text(strings.t('exportMarkdown')),
                ),
                PopupMenuItem(
                  value: 'exportText',
                  child: Text(strings.t('exportText')),
                ),
                PopupMenuItem(
                  value: _lockHash == null ? 'lock' : 'unlock',
                  child: Text(
                    strings.t(_lockHash == null ? 'lockNote' : 'unlockNote'),
                  ),
                ),
                PopupMenuItem(
                  value: 'history',
                  child: Text(strings.t('noteHistory')),
                ),
                const PopupMenuDivider(),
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
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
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
                    if (_finding) ...[
                      _FindReplaceBar(
                        find: _findController,
                        replace: _replaceController,
                        onReplace: _replaceNext,
                        onReplaceAll: _replaceEverywhere,
                        onClose: () => setState(() => _finding = false),
                      ),
                      const SizedBox(height: Space.xs),
                    ],
                    _FormatBar(controller: _quill, strings: strings),
                    const SizedBox(height: Space.xs),
                    Expanded(
                      child: QuillEditor.basic(
                        controller: _quill,
                        focusNode: _editorFocus,
                        config: QuillEditorConfig(
                          placeholder: strings.t('noteBody'),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    // Everything under the editor scrolls in a band of its own.
                    // With the keyboard up the screen loses about a fifth of
                    // its height, and a Column that keeps the editor and these
                    // controls both fixed overflowed by 121 pixels: the note
                    // could not be coloured, reminded or turned into a task
                    // without closing the keyboard first.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * 0.5,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                    Row(
                      children: [
                        Text(
                          '${Numerals.of('$_wordCount', isArabic: strings.isArabic)} ${strings.t('words')}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: Space.m),
                        Text(
                          '${Numerals.of('${_bodyController.text.length}', isArabic: strings.isArabic)} ${strings.t('characters')}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    // One field, with the new-folder action inside it: the
                    // square button that sat beside the field was clipped by
                    // the row and read as a broken control.
                    DropdownButtonFormField<String?>(
                      initialValue: _folderId,
                      isDense: true,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: strings.t('folders'),
                        prefixIcon: const Icon(Icons.folder_outlined, size: 18),
                        suffixIcon: IconButton(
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
                          icon: const Icon(
                            Icons.create_new_folder_outlined,
                            size: 20,
                          ),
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
                    const SizedBox(height: Space.m),
                    // The three actions are one row of equal buttons: stacked
                    // chips of different widths read as a list of options
                    // rather than the three things a note can carry.
                    Row(
                      children: [
                        Expanded(
                          child: _NoteAction(
                            icon: Icons.sell_outlined,
                            label: strings.t('addTag'),
                            onPressed: _promptForTag,
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: _NoteAction(
                            icon: Icons.image_outlined,
                            label: strings.t(L.addImage),
                            onPressed: _addImage,
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: _NoteAction(
                            icon: Icons.link,
                            label: strings.t(L.linkTask),
                            onPressed: () => _linkTask(context, ref),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.s),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _addSketch,
                            icon: const Icon(Icons.draw_outlined, size: 18),
                            label: Text(strings.t('sketch')),
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _addVoiceNote,
                            icon: const Icon(Icons.mic_none, size: 18),
                            label: Text(strings.t('voiceNote')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.s),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _pickCover,
                        icon: Icon(
                          _coverPath == null
                              ? Icons.image_outlined
                              : Icons.hide_image_outlined,
                          size: 18,
                        ),
                        label: Text(
                          strings.t(
                            _coverPath == null ? 'noteCover' : 'removeCover',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.s),
                    // A note that turns out to be something to do, in one
                    // press: the task carries the note's words and stays
                    // linked to it, so neither copy goes missing.
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _convertToTask(context, ref),
                        icon: const Icon(Icons.playlist_add_check, size: 18),
                        label: Text(strings.t(L.noteToTask)),
                      ),
                    ),
                    const SizedBox(height: Space.s),
                    _ColorRow(
                      selected: _colorHex,
                      label: strings.t(L.noteColor),
                      noneLabel: strings.t(L.noteColorNone),
                      onPick: (hex) {
                        setState(() => _colorHex = hex);
                        _save();
                      },
                    ),
                    const SizedBox(height: Space.xs),
                    _ReminderRow(
                      value: _reminderAt,
                      locale: strings.locale.languageCode,
                      onPick: _pickReminder,
                      onClear: () async {
                        setState(() => _reminderAt = null);
                        await _save();
                      },
                    ),
                    const SizedBox(height: Space.m),
                    // What is already on the note, above the actions that add
                    // to it: the tags, the pictures and the linked tasks.
                    if (_tags.isNotEmpty) ...[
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
                        ],
                      ),
                      const SizedBox(height: Space.s),
                    ],
                    _NoteFiles(noteId: _id, onRemove: _removeAttachment),
                    _LinkedTasks(noteId: _id),
                          ],
                        ),
                      ),
                    ),
                  ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Picks a task to tie this note to. Every task, not the current view's
  /// list: a note can be tied to a task that is not in today's filter.
  /// Turns the note into a task: its title becomes the task's title, its
  /// words its notes, and the two stay linked so the task can be found from
  /// the note and the note from the task.
  Future<void> _convertToTask(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final controller = TextEditingController(
          text: _titleController.text.trim().isEmpty
              ? _firstLine()
              : _titleController.text.trim(),
        );
        return AlertDialog(
          title: Text(strings.t(L.noteToTask)),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: strings.t('taskTitle')),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: Text(strings.t(L.noteToTask)),
            ),
          ],
        );
      },
    );
    if (title == null || title.isEmpty || !context.mounted) return;
    await _save();
    final id = const Uuid().v4();
    final now = DateTime.now();
    await ref
        .read(taskRepositoryProvider)
        .save(
          TaskItem(
            id: id,
            title: title,
            notes: _bodyController.text.trim().isEmpty
                ? null
                : _bodyController.text.trim(),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await ref.read(noteRepositoryProvider).linkTask(_id, id);
    if (!context.mounted) return;
    showToast(context, strings.t(L.noteToTaskDone));
  }

  /// The note's first line, for a task title when the note has no title.
  String _firstLine() {
    final text = _bodyController.text.trim();
    if (text.isEmpty) return '';
    final line = text.split('\n').first.trim();
    return line.length <= 80 ? line : '${line.substring(0, 80)}…';
  }

  Future<void> _linkTask(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final tasks = ref.read(boardTasksProvider).value ?? const <TaskItem>[];
    final linked = ref.read(noteTaskIdsProvider(_id)).value ?? const <String>[];
    final open = tasks.where((t) => !linked.contains(t.id)).toList();
    if (open.isEmpty) {
      showToast(context, strings.t(L.noTasksToLink));
      return;
    }
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final task in open)
              ListTile(
                leading: const Icon(Icons.check_circle_outline_rounded),
                title: Text(task.title),
                onTap: () => Navigator.of(sheetContext).pop(task.id),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    await ref.read(noteRepositoryProvider).linkTask(_id, chosen);
  }

  /// Copies the picked image into the app's own folder and hangs it on the
  /// note. The picker hands back a path in a cache the system clears, so a row
  /// pointing at it would show a broken image a week later.
  Future<void> _addImage() async {
    final strings = context.strings;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        imageQuality: 88,
      );
      if (picked == null) return;
      // The note has to exist before its file does: the row points at a note.
      await _save();
      final directory = await ref.read(documentsDirectoryProvider)();
      final folder = Directory('${directory.path}/note-files');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final extension = picked.path.split('.').last.toLowerCase();
      final id = const Uuid().v4();
      final target = '${folder.path}/$id.$extension';
      await File(picked.path).copy(target);
      await ref
          .read(noteRepositoryProvider)
          .addAttachment(
            NoteAttachment(
              id: id,
              noteId: _id,
              path: target,
              name: picked.name,
              addedAt: DateTime.now(),
            ),
          );
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) showToast(context, strings.t(S.actionFailed));
    }
  }

  /// Chooses the picture that sits at the top of the note in the list, or takes
  /// it away when the note already has one.
  Future<void> _pickCover() async {
    final strings = context.strings;
    if (_coverPath != null) {
      setState(() => _coverPath = null);
      await _save();
      return;
    }
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (picked == null) return;
      final directory = await ref.read(documentsDirectoryProvider)();
      final folder = Directory('${directory.path}/note-files');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final id = const Uuid().v4();
      final target = '${folder.path}/cover-$id.${picked.path.split('.').last}';
      await File(picked.path).copy(target);
      if (!mounted) return;
      setState(() => _coverPath = target);
      await _save();
    } catch (_) {
      if (mounted) showToast(context, strings.t(S.actionFailed));
    }
  }

  /// Records a voice note and keeps it with the note's files.
  Future<void> _addVoiceNote() async {
    final strings = context.strings;
    try {
      await _save();
      final directory = await ref.read(documentsDirectoryProvider)();
      final folder = Directory('${directory.path}/note-files');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      if (!mounted) return;
      final path = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (_) => NoteRecorderPage(directory: folder),
        ),
      );
      if (path == null || !mounted) return;
      await ref
          .read(noteRepositoryProvider)
          .addAttachment(
            NoteAttachment(
              id: const Uuid().v4(),
              noteId: _id,
              path: path,
              name: path.split('/').last,
              addedAt: DateTime.now(),
            ),
          );
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) showToast(context, strings.t(S.actionFailed));
    }
  }

  /// Draws on a page of paper and keeps the drawing as a file on the note.
  Future<void> _addSketch() async {
    final strings = context.strings;
    final bytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(builder: (_) => const NoteSketchPage()),
    );
    if (bytes == null || !mounted) return;
    try {
      await _save();
      final directory = await ref.read(documentsDirectoryProvider)();
      final folder = Directory('${directory.path}/note-files');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final id = const Uuid().v4();
      final target = '${folder.path}/$id.png';
      await File(target).writeAsBytes(bytes, flush: true);
      await ref
          .read(noteRepositoryProvider)
          .addAttachment(
            NoteAttachment(
              id: id,
              noteId: _id,
              path: target,
              name: 'sketch.png',
              addedAt: DateTime.now(),
            ),
          );
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) showToast(context, strings.t(S.actionFailed));
    }
  }

  Future<void> _removeAttachment(NoteAttachment attachment) async {
    await ref.read(noteRepositoryProvider).removeAttachment(attachment.id);
    // The row is gone either way; a file the app can no longer reach is only
    // clutter, so its absence is not an error.
    try {
      final file = File(attachment.path);
      if (file.existsSync()) await file.delete();
    } catch (_) {}
    if (mounted) setState(() {});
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

/// The files hung on a note: a strip of thumbnails and one way to add another.
class _NoteFiles extends ConsumerWidget {
  const _NoteFiles({required this.noteId, required this.onRemove});

  final String noteId;
  final Future<void> Function(NoteAttachment) onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final files =
        ref.watch(noteAttachmentsProvider(noteId)).value ??
        const <NoteAttachment>[];
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final file in files)
          _Thumb(file: file, onRemove: () => onRemove(file)),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.file, required this.onRemove});

  final NoteAttachment file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final exists = File(file.path).existsSync();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: Radii.fieldBorder,
          ),
          clipBehavior: Clip.antiAlias,
          child: file.isImage && exists
              ? Image.file(File(file.path), fit: BoxFit.cover)
              : Icon(
                  // A file that is gone still deserves its row: the user can
                  // see what was there and remove it.
                  exists
                      ? Icons.insert_drive_file_outlined
                      : Icons.broken_image_outlined,
                  size: 22,
                ),
        ),
        PositionedDirectional(
          top: -6,
          end: -6,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: 13,
                color: Theme.of(context).colorScheme.onError,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The tasks this note belongs to, and the one way to add another.
class _LinkedTasks extends ConsumerWidget {
  const _LinkedTasks({required this.noteId});

  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final ids =
        ref.watch(noteTaskIdsProvider(noteId)).value ?? const <String>[];
    // Every task, not the current view's list: a note can be tied to a task
    // that is not in today's filter.
    final tasks = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
    final byId = {for (final task in tasks) task.id: task};
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final id in ids)
          InputChip(
            avatar: const Icon(Icons.check_circle_outline_rounded, size: 15),
            label: Text(byId[id]?.title ?? strings.t(L.linkedTasks)),
            onDeleted: () =>
                ref.read(noteRepositoryProvider).unlinkTask(noteId, id),
          ),
      ],
    );
  }
}

/// One of the three things a note can carry, drawn as a button of the same
/// size as its neighbours: the row only reads as a row when the three agree.
class _NoteAction extends StatelessWidget {
  const _NoteAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(58),
        padding: const EdgeInsets.symmetric(horizontal: Space.xs),
        shape: RoundedRectangleBorder(borderRadius: Radii.fieldBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The formatting the editor offers, on one line of buttons.
///
/// Each button applies to the selection, the way a word processor does, so the
/// note is written the way it looks. The paragraph styles replace one another
/// (a heading is not also a quote), which is what the user expects from a
/// toolbar rather than from typed markup.
class _FormatBar extends StatelessWidget {
  const _FormatBar({required this.controller, required this.strings});

  final QuillController controller;
  final AppStrings strings;

  static const _paragraph = [
    Attribute.h1,
    Attribute.h2,
    Attribute.h3,
    Attribute.ul,
    Attribute.ol,
    Attribute.blockQuote,
    Attribute.codeBlock,
    Attribute.checked,
  ];

  void _toggle(Attribute attribute) {
    final current = controller.getSelectionStyle().attributes[attribute.key];
    if (attribute.key == Attribute.checked.key ||
        attribute.key == Attribute.unchecked.key) {
      final checked = current?.value == Attribute.checked.value;
      controller.formatSelection(
        checked ? Attribute.unchecked : Attribute.checked,
      );
      return;
    }
    if (attribute.isInline || attribute.key == Attribute.codeBlock.key) {
      controller.formatSelection(
        current == null ? attribute : Attribute.clone(attribute, null),
      );
      return;
    }
    // A paragraph style replaces whatever block style the line already has.
    final active = _paragraph.any(
      (candidate) =>
          candidate.key != Attribute.checked.key &&
          candidate.key != Attribute.unchecked.key &&
          controller.getSelectionStyle().attributes[candidate.key]?.value ==
              candidate.value,
    );
    controller.formatSelection(
      active ? Attribute.clone(attribute, null) : attribute,
    );
  }

  bool _isOn(Attribute attribute) {
    if (attribute.key == Attribute.checked.key) {
      return controller.getSelectionStyle().attributes.containsKey(
        Attribute.checked.key,
      );
    }
    return controller.getSelectionStyle().attributes.containsKey(attribute.key);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final buttons = <Widget>[
      _button(context, Icons.format_bold, Attribute.bold),
      _button(context, Icons.format_italic, Attribute.italic),
      _button(context, Icons.format_underlined, Attribute.underline),
      _button(context, Icons.format_strikethrough, Attribute.strikeThrough),
      _divider(theme),
      _text(context, 'H1', Attribute.h1),
      _text(context, 'H2', Attribute.h2),
      _text(context, 'H3', Attribute.h3),
      _divider(theme),
      _button(context, Icons.format_list_bulleted, Attribute.ul),
      _button(context, Icons.format_list_numbered, Attribute.ol),
      _button(context, Icons.checklist, Attribute.checked),
      _divider(theme),
      _button(context, Icons.format_quote, Attribute.blockQuote),
      _button(context, Icons.code, Attribute.codeBlock),
      _button(
        context,
        Icons.horizontal_rule,
        null,
        onTap: () {
          final index = controller.selection.baseOffset;
          final length = controller.selection.extentOffset - index;
          if (length > 0) {
            controller.replaceText(
              index,
              length,
              '\n———\n',
              const TextSelection.collapsed(offset: 0),
            );
          } else {
            final at = index < 0 ? controller.document.length - 1 : index;
            controller.replaceText(
              at,
              0,
              '\n———\n',
              TextSelection.collapsed(offset: at + 5),
            );
          }
        },
        tooltip: strings.t('divider'),
      ),
      _divider(theme),
      IconButton(
        tooltip: strings.t('clearFormatting'),
        onPressed: () {
          for (final attribute in [
            Attribute.bold,
            Attribute.italic,
            Attribute.underline,
            Attribute.strikeThrough,
            Attribute.h1,
            Attribute.h2,
            Attribute.h3,
            Attribute.ul,
            Attribute.ol,
            Attribute.blockQuote,
            Attribute.codeBlock,
            Attribute.checked,
            Attribute.unchecked,
          ]) {
            controller.formatSelection(Attribute.clone(attribute, null));
          }
        },
        icon: Icon(Icons.format_clear, size: 18, color: colors.textSecondary),
      ),
    ];
    // Wrapped, not scrolled: a formatting button the user has to hunt for by
    // sliding a strip is a button that is not there.
    return Wrap(children: buttons);
  }

  Widget _divider(ThemeData theme) => Container(
    width: 1,
    height: 20,
    margin: const EdgeInsets.symmetric(horizontal: Space.xs),
    color: theme.dividerColor,
  );

  Widget _button(
    BuildContext context,
    IconData icon,
    Attribute? attribute, {
    VoidCallback? onTap,
    String? tooltip,
  }) {
    final on = attribute != null && _isOn(attribute);
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onTap ?? (attribute == null ? null : () => _toggle(attribute)),
      icon: Icon(
        icon,
        size: 18,
        color: on ? context.colors.brand : context.colors.textSecondary,
      ),
    );
  }

  Widget _text(BuildContext context, String label, Attribute attribute) {
    final on = _isOn(attribute);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _toggle(attribute),
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: on
              ? context.colors.brand.withValues(alpha: 0.12)
              : Colors.transparent,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: on ? context.colors.brand : context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// The colours a note can take, as a row of dots the user taps.
class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.selected,
    required this.label,
    required this.noneLabel,
    required this.onPick,
  });

  final String? selected;
  final String label;
  final String noneLabel;
  final ValueChanged<String?> onPick;

  static const colors = <String>[
    '#F2C94C',
    '#6FCF97',
    '#56CCF2',
    '#BB6BD9',
    '#F2994A',
    '#EB5757',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: Space.s),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _dot(
                  context,
                  hex: null,
                  tooltip: noneLabel,
                  onTap: () => onPick(null),
                ),
                for (final hex in colors)
                  _dot(
                    context,
                    hex: hex,
                    tooltip: hex,
                    onTap: () => onPick(hex),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dot(
    BuildContext context, {
    required String? hex,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final isSelected = (selected ?? '') == (hex ?? '');
    final value = hex == null
        ? Theme.of(context).colorScheme.surface
        : Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: Space.xs),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: value,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).dividerColor,
                width: isSelected ? 2.5 : 1,
              ),
            ),
            child: hex == null
                ? Icon(
                    Icons.format_color_reset,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Find and replace, over the note the user is looking at.
class _FindReplaceBar extends StatelessWidget {
  const _FindReplaceBar({
    required this.find,
    required this.replace,
    required this.onReplace,
    required this.onReplaceAll,
    required this.onClose,
  });

  final TextEditingController find;
  final TextEditingController replace;
  final VoidCallback onReplace;
  final VoidCallback onReplaceAll;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Container(
      padding: const EdgeInsets.all(Space.xs),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: find,
                  autofocus: true,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: strings.t('find'),
                    prefixIcon: const Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.t('close'),
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: replace,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: strings.t('replaceWith'),
                    prefixIcon: const Icon(Icons.find_replace, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: Space.xs),
              OutlinedButton(
                onPressed: onReplace,
                child: Text(strings.t('replace')),
              ),
              const SizedBox(width: Space.xs),
              FilledButton(
                onPressed: onReplaceAll,
                child: Text(strings.t('replaceAll')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The note's reminder: one line that says when it is, or asks for one.
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.value,
    required this.locale,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? value;
  final String locale;
  final Future<void> Function() onPick;
  final Future<void> Function() onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;
    return Row(
      children: [
        Icon(
          value == null ? Icons.alarm_add_outlined : Icons.alarm_on,
          size: 18,
          color: value == null
              ? theme.colorScheme.onSurfaceVariant
              : context.colors.brand,
        ),
        const SizedBox(width: Space.xs),
        Expanded(
          child: Text(
            value == null
                ? strings.t('noteReminder')
                : '${Dates.dayMonth(value!, locale)} · ${Dates.time(value!, locale)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: value == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
            ),
          ),
        ),
        if (value != null)
          IconButton(
            tooltip: strings.t('remove'),
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
            icon: const Icon(Icons.close, size: 16),
          ),
        TextButton(
          onPressed: onPick,
          child: Text(
            value == null ? strings.t('addReminder') : strings.t('change'),
          ),
        ),
      ],
    );
  }
}

/// The three files a note can leave as.
enum NoteExportFormat {
  pdf('application/pdf'),
  markdown('text/markdown'),
  text('text/plain');

  const NoteExportFormat(this.mime);

  final String mime;
}
