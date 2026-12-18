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
}
