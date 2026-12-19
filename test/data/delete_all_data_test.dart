import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;
  late DriftNoteRepository notes;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
    notes = DriftNoteRepository(db);
  });

  tearDown(() async => db.close());

  Note note() => Note(
    id: 'n1',
    title: 'خطة الأسبوع',
    body: 'مراجعة الميزانية',
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  test('a list that is open when everything is deleted sees the wipe', () async {
    await notes.save(note());

    // What the notes screen does: watch the table and redraw on every change.
    final seen = <int>[];
    final subscription = notes.watch().listen((rows) => seen.add(rows.length));
    addTearDown(subscription.cancel);

    await pumpEventQueue();
    expect(seen.last, 1);

    await settings.deleteAllData();
    await pumpEventQueue();

    expect(
      seen.last,
      0,
      reason:
          'the delete goes through drift so every open stream hears about it; '
          'a raw DELETE leaves the screen showing rows that are gone',
    );
  });

  test('deleting everything deletes the copies of the user\'s files', () async {
    final support = await Directory.systemTemp.createTemp('joesph-support');
    addTearDown(() async {
      if (await support.exists()) await support.delete(recursive: true);
    });
    final scoped = DriftSettingsRepository(
      db,
      supportDirectory: () async => support,
    );

    // What an import leaves behind: a document copy and a book copy, both
    // inside the app's own storage, with rows pointing at them.
    final files = Directory('${support.path}/files')..createSync(recursive: true);
    final books = Directory('${support.path}/books')..createSync(recursive: true);
    File('${files.path}/doc-1-lease.pdf').writeAsBytesSync([1, 2, 3]);
    File('${books.path}/book-1.pdf').writeAsBytesSync([4, 5, 6]);
    // The database itself lives here too and must survive: wiping the records
    // is not deleting the app's own storage.
    File('${support.path}/joesph.sqlite').writeAsBytesSync([7]);

    await scoped.deleteAllData();

    expect(
      files.existsSync(),
      isFalse,
      reason:
          'the row that pointed at the copy is gone, so the copy is an orphan '
          'holding the user\'s document',
    );
    expect(books.existsSync(), isFalse);
    expect(
      File('${support.path}/joesph.sqlite').existsSync(),
      isTrue,
      reason: 'only the copies go, not the database the app runs on',
    );
  });
}
