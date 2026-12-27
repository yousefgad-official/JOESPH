import '../models/note_version.dart';
import '../models/note.dart';
import '../models/note_attachment.dart';

enum NoteView { active, favorites, archived, trash }

abstract class NoteRepository {
  Stream<List<Note>> watch({
    NoteView view = NoteView.active,
    String? folderId,
    String? query,
    String? tag,
  });

  Future<Note?> findById(String id);

  Future<void> save(Note note);

  Future<void> setFlags(
    String id, {
    bool? pinned,
    bool? favorite,
    bool? archived,
  });

  Future<void> moveToTrash(String id);

  Future<void> restore(String id);

  Future<void> deletePermanently(String id);

  Stream<List<Folder>> watchFolders();

  Future<void> saveFolder(Folder folder);

  Future<void> deleteFolder(String id);

  /// All tag names in use, for the filter row.
  Stream<List<String>> watchTags();

  /// The notes that carry a reminder, soonest first.
  Stream<List<Note>> watchReminders();

  /// Keeps the state a note was in before the current save, so a change can be
  /// undone. The newest [keep] are kept and the rest dropped.
  Future<void> saveVersion(Note note, {int keep = 20});

  /// The earlier states of one note, newest first.
  Stream<List<NoteVersion>> watchVersions(String noteId);

  /// Puts an earlier state back on the note.
  Future<void> restoreVersion(String noteId, NoteVersion version);

  /// Replaces the tags of a note, creating any tag that does not exist yet.
  Future<void> setTags(String noteId, List<String> tagNames);

  /// The files hung on one note, oldest first.
  Stream<List<NoteAttachment>> watchAttachments(String noteId);

  Future<void> addAttachment(NoteAttachment attachment);

  /// Drops the row. The caller deletes the file: the repository does not own
  /// the filesystem.
  Future<void> removeAttachment(String id);

  /// The tasks a note is tied to.
  Stream<List<String>> watchTaskIds(String noteId);

  Future<void> linkTask(String noteId, String taskId);

  Future<void> unlinkTask(String noteId, String taskId);
}
