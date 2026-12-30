import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/note.dart';
import '../../domain/models/note_attachment.dart';
import '../../domain/models/note_version.dart';
import '../../domain/repositories/note_repository.dart';
import '../db/app_database.dart';

class DriftNoteRepository implements NoteRepository {
  DriftNoteRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Note>> watch({
    NoteView view = NoteView.active,
    String? folderId,
    String? query,
    String? tag,
  }) {
    final select = _db.select(_db.notes);
    switch (view) {
      case NoteView.active:
        select.where((t) => t.deletedAt.isNull());
        select.where((t) => t.archived.equals(false));
      case NoteView.favorites:
        select.where((t) => t.deletedAt.isNull());
        select.where((t) => t.favorite.equals(true));
      case NoteView.archived:
        select.where((t) => t.deletedAt.isNull());
        select.where((t) => t.archived.equals(true));
      case NoteView.trash:
        select.where((t) => t.deletedAt.isNotNull());
    }
    if (folderId != null) {
      select.where((t) => t.folderId.equals(folderId));
    }
    final trimmed = query?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final pattern = '%${trimmed.toLowerCase()}%';
      select.where(
        (t) => t.title.lower().like(pattern) | t.body.lower().like(pattern),
      );
    }
    final wantedTag = tag?.trim();
    if (wantedTag != null && wantedTag.isNotEmpty) {
      // The tag lives in its own table: the notes carrying it are the ones
      // whose id appears in the join, which keeps one query for the list.
      final tagIds = _db.selectOnly(_db.tags)
        ..addColumns([_db.tags.id])
        ..where(_db.tags.name.equals(wantedTag));
      final tagged = _db.selectOnly(_db.noteTags)
        ..addColumns([_db.noteTags.noteId])
        ..where(_db.noteTags.tagId.isInQuery(tagIds));
      select.where((t) => t.id.isInQuery(tagged));
    }
    select.orderBy([
      (t) => OrderingTerm.desc(t.pinned),
      (t) => OrderingTerm.desc(t.updatedAt),
    ]);

    return select.watch().asyncMap(_withTags);
  }

  @override
  Future<void> saveVersion(Note note, {int keep = 20}) async {
    final existing =
        await (_db.select(_db.noteVersions)
              ..where((t) => t.noteId.equals(note.id))
              ..orderBy([(t) => OrderingTerm.desc(t.savedAt)]))
            .get();
    // Typing the same words again is not a new state worth keeping.
    if (existing.isNotEmpty &&
        existing.first.body == note.body &&
        existing.first.title == note.title) {
      return;
    }
    await _db
        .into(_db.noteVersions)
        .insert(
          NoteVersionsCompanion.insert(
            id: const Uuid().v4(),
            noteId: note.id,
            title: Value(note.title),
            body: Value(note.body),
            bodyDelta: Value(note.bodyDelta),
            savedAt: DateTime.now(),
          ),
        );
    for (final old in existing.skip(keep - 1)) {
      await (_db.delete(
        _db.noteVersions,
      )..where((t) => t.id.equals(old.id))).go();
    }
  }

  @override
  Stream<List<NoteVersion>> watchVersions(String noteId) {
    final select = _db.select(_db.noteVersions)
      ..where((t) => t.noteId.equals(noteId))
      ..orderBy([(t) => OrderingTerm.desc(t.savedAt)]);
    return select.watch().map(
      (rows) => [
        for (final row in rows)
          NoteVersion(
            id: row.id,
            noteId: row.noteId,
            title: row.title,
            body: row.body,
            bodyDelta: row.bodyDelta,
            savedAt: row.savedAt,
          ),
      ],
    );
  }

  @override
  Future<void> restoreVersion(String noteId, NoteVersion version) async {
    final note = await findById(noteId);
    if (note == null) return;
    await save(
      note.copyWith(
        title: version.title,
        body: version.body,
        bodyDelta: version.bodyDelta,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Stream<List<Note>> watchReminders() {
    final select = _db.select(_db.notes)
      ..where((t) => t.reminderAt.isNotNull())
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.reminderAt)]);
    return select.watch().asyncMap(_withTags);
  }

  Future<List<Note>> _withTags(List<NoteRow> rows) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((row) => row.id).toList();
    final tagRows = await (_db.select(_db.noteTags).join([
      innerJoin(_db.tags, _db.tags.id.equalsExp(_db.noteTags.tagId)),
    ])..where(_db.noteTags.noteId.isIn(ids))).get();

    final byNote = <String, List<String>>{};
    for (final row in tagRows) {
      final noteId = row.readTable(_db.noteTags).noteId;
      final name = row.readTable(_db.tags).name;
      byNote.putIfAbsent(noteId, () => []).add(name);
    }

    return rows
        .map(
          (row) => Note(
            id: row.id,
            title: row.title,
            body: row.body,
            bodyDelta: row.bodyDelta,
            colorHex: row.colorHex,
            reminderAt: row.reminderAt,
            coverPath: row.coverPath,
            lockHash: row.lockHash,
            lockSalt: row.lockSalt,
            folderId: row.folderId,
            tags: byNote[row.id] ?? const [],
            pinned: row.pinned,
            favorite: row.favorite,
            archived: row.archived,
            deletedAt: row.deletedAt,
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Note?> findById(String id) async {
    final row = await (_db.select(
      _db.notes,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final notes = await _withTags([row]);
    return notes.isEmpty ? null : notes.first;
  }

  @override
  Future<void> save(Note note) async {
    // The note and its tags are one write: a failure between them used to leave
    // a note whose tags did not match what the editor showed.
    await _db.transaction(() async {
      await _db
          .into(_db.notes)
          .insertOnConflictUpdate(
            NotesCompanion.insert(
              id: note.id,
              title: Value(note.title),
              body: Value(note.body),
              bodyDelta: Value(note.bodyDelta),
              colorHex: Value(note.colorHex),
              reminderAt: Value(note.reminderAt),
              coverPath: Value(note.coverPath),
              lockHash: Value(note.lockHash),
              lockSalt: Value(note.lockSalt),
              folderId: Value(note.folderId),
              pinned: Value(note.pinned),
              favorite: Value(note.favorite),
              archived: Value(note.archived),
              deletedAt: Value(note.deletedAt),
              createdAt: note.createdAt,
              updatedAt: note.updatedAt,
            ),
          );
      await setTags(note.id, note.tags);
    });
  }

  @override
  Future<void> setFlags(
    String id, {
    bool? pinned,
    bool? favorite,
    bool? archived,
  }) async {
    await (_db.update(_db.notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        pinned: pinned == null ? const Value.absent() : Value(pinned),
        favorite: favorite == null ? const Value.absent() : Value(favorite),
        archived: archived == null ? const Value.absent() : Value(archived),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> moveToTrash(String id) async {
    await (_db.update(_db.notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> restore(String id) async {
    await (_db.update(_db.notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> deletePermanently(String id) async {
    await (_db.delete(_db.noteTags)..where((t) => t.noteId.equals(id))).go();
    // A deleted note takes its files' rows with it: a row without a note is a
    // file nothing can ever show or remove.
    await (_db.delete(
      _db.noteAttachments,
    )..where((t) => t.noteId.equals(id))).go();
    // Its links go with it, for the same reason its files do.
    await (_db.delete(
      _db.noteTaskLinks,
    )..where((t) => t.noteId.equals(id))).go();
    await (_db.delete(_db.notes)..where((t) => t.id.equals(id))).go();
  }

  @override
  Stream<List<NoteAttachment>> watchAttachments(String noteId) {
    final select = _db.select(_db.noteAttachments)
      ..where((t) => t.noteId.equals(noteId))
      ..orderBy([(t) => OrderingTerm.asc(t.addedAt)]);
    return select.watch().map(
      (rows) => rows
          .map(
            (row) => NoteAttachment(
              id: row.id,
              noteId: row.noteId,
              path: row.path,
              name: row.name,
              addedAt: row.addedAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<void> addAttachment(NoteAttachment attachment) async {
    await _db
        .into(_db.noteAttachments)
        .insertOnConflictUpdate(
          NoteAttachmentsCompanion.insert(
            id: attachment.id,
            noteId: attachment.noteId,
            path: attachment.path,
            name: Value(attachment.name),
            addedAt: attachment.addedAt,
          ),
        );
  }

  @override
  Stream<List<String>> watchTaskIds(String noteId) {
    final select = _db.select(_db.noteTaskLinks)
      ..where((t) => t.noteId.equals(noteId));
    return select.watch().map((rows) => rows.map((row) => row.taskId).toList());
  }

  @override
  Future<void> linkTask(String noteId, String taskId) async {
    await _db
        .into(_db.noteTaskLinks)
        .insertOnConflictUpdate(
          NoteTaskLinksCompanion.insert(
            noteId: noteId,
            taskId: taskId,
            createdAt: DateTime.now(),
          ),
        );
  }

  @override
  Future<void> unlinkTask(String noteId, String taskId) async {
    await (_db.delete(
      _db.noteTaskLinks,
    )..where((t) => t.noteId.equals(noteId) & t.taskId.equals(taskId))).go();
  }

  @override
  Future<void> removeAttachment(String id) async {
    await (_db.delete(_db.noteAttachments)..where((t) => t.id.equals(id))).go();
  }

  @override
  Stream<List<Folder>> watchFolders() {
    final select = _db.select(_db.folders)
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return select.watch().map(
      (rows) => rows
          .map(
            (row) => Folder(
              id: row.id,
              name: row.name,
              parentId: row.parentId,
              createdAt: row.createdAt,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<void> saveFolder(Folder folder) async {
    await _db
        .into(_db.folders)
        .insertOnConflictUpdate(
          FoldersCompanion.insert(
            id: folder.id,
            name: folder.name,
            parentId: Value(folder.parentId),
            createdAt: folder.createdAt,
          ),
        );
  }

  @override
  Future<void> deleteFolder(String id) async {
    // A folder that holds subfolders used to fail on the parent key with
    // nothing on screen. They move up a level instead, and their notes with
    // them, in one write.
    await _db.transaction(() async {
      await (_db.update(_db.folders)..where((t) => t.parentId.equals(id)))
          .write(const FoldersCompanion(parentId: Value(null)));
      await (_db.update(_db.notes)..where((t) => t.folderId.equals(id))).write(
        const NotesCompanion(folderId: Value(null)),
      );
      await (_db.delete(_db.folders)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Stream<List<String>> watchTags() {
    final select = _db.select(_db.tags)
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return select.watch().map(
      (rows) => rows.map((row) => row.name).toList(growable: false),
    );
  }

  @override
  Future<void> setTags(String noteId, List<String> tagNames) async {
    final cleaned = <String>{};
    for (final name in tagNames) {
      final trimmed = name.trim();
      if (trimmed.isNotEmpty) cleaned.add(trimmed);
    }

    await (_db.delete(
      _db.noteTags,
    )..where((t) => t.noteId.equals(noteId))).go();
    if (cleaned.isEmpty) return;

    final existing = await _db.select(_db.tags).get();
    final byName = {for (final tag in existing) tag.name: tag.id};
    final now = DateTime.now();
    final toCreate = <TagsCompanion>[];
    final tagIds = <String>[];

    for (final name in cleaned) {
      final id = byName[name];
      if (id != null) {
        tagIds.add(id);
      } else {
        final newId = const Uuid().v4();
        toCreate.add(
          TagsCompanion.insert(id: newId, name: name, createdAt: now),
        );
        tagIds.add(newId);
      }
    }

    await _db.transaction(() async {
      if (toCreate.isNotEmpty) {
        await _db.batch((batch) => batch.insertAll(_db.tags, toCreate));
      }
      await _db.batch(
        (batch) => batch.insertAll(_db.noteTags, [
          for (final tagId in tagIds)
            NoteTagsCompanion.insert(noteId: noteId, tagId: tagId),
        ]),
      );
    });
  }
}
