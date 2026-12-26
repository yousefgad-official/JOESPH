import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/domain/models/note_attachment.dart';

/// Files hung on a note. The row is what the editor shows and what a backup
/// carries, so it has to appear, go away, and go away with its note.
void main() {
  late AppDatabase db;
  late DriftNoteRepository repository;

  final now = DateTime(2026, 12, 26, 23);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftNoteRepository(db);
  });

  tearDown(() => db.close());

  Future<Note> seedNote(String id) async {
    final note = Note(
      id: id,
      title: 'ملاحظة',
      body: 'نص',
      createdAt: now,
      updatedAt: now,
    );
    await repository.save(note);
    return note;
  }

  NoteAttachment file(String id, String noteId, String path) => NoteAttachment(
    id: id,
    noteId: noteId,
    path: path,
    name: path.split('/').last,
    addedAt: now,
  );

  test('a file added to a note comes back on that note only', () async {
    await seedNote('n1');
    await seedNote('n2');
    await repository.addAttachment(file('a1', 'n1', '/files/a1.jpg'));

    final onNote = await repository.watchAttachments('n1').first;
    expect(onNote, hasLength(1));
    expect(onNote.single.path, '/files/a1.jpg');
    expect(onNote.single.name, 'a1.jpg');
    expect(await repository.watchAttachments('n2').first, isEmpty);
  });

  test('files come back in the order they were added', () async {
    await seedNote('n1');
    await repository.addAttachment(file('a2', 'n1', '/files/second.png'));
    await repository.addAttachment(
      NoteAttachment(
        id: 'a1',
        noteId: 'n1',
        path: '/files/first.png',
        name: 'first.png',
        addedAt: now.subtract(const Duration(minutes: 5)),
      ),
    );

    final files = await repository.watchAttachments('n1').first;
    expect(files.map((f) => f.id), ['a1', 'a2']);
  });

  test('removing a file leaves the note and the other files', () async {
    await seedNote('n1');
    await repository.addAttachment(file('a1', 'n1', '/files/a1.jpg'));
    await repository.addAttachment(file('a2', 'n1', '/files/a2.jpg'));

    await repository.removeAttachment('a1');

    final files = await repository.watchAttachments('n1').first;
    expect(files.map((f) => f.id), ['a2']);
  });

  test('deleting a note for good takes its files with it', () async {
    await seedNote('n1');
    await repository.addAttachment(file('a1', 'n1', '/files/a1.jpg'));

    await repository.deletePermanently('n1');

    expect(await repository.watchAttachments('n1').first, isEmpty);
    expect(await repository.watch().first, isEmpty);
  });

  test('the extension decides whether it can be drawn as an image', () {
    expect(file('a', 'n', '/files/a.JPG').isImage, isTrue);
    expect(file('a', 'n', '/files/a.heic').isImage, isTrue);
    expect(file('a', 'n', '/files/a.pdf').isImage, isFalse);
    expect(file('a', 'n', '/files/a.txt').isImage, isFalse);
  });
}
