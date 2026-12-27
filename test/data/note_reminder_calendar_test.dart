import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  test('a note reminder shows in the calendar on its own day', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftNoteRepository(db);
    await repository.save(
      Note(
        id: 'n1',
        title: 'اتصل بالبنك',
        body: 'نص',
        reminderAt: DateTime(2026, 12, 28, 10, 30),
        createdAt: DateTime(2026, 12, 27),
        updatedAt: DateTime(2026, 12, 27),
      ),
    );
    await repository.save(
      Note(
        id: 'n2',
        title: 'من غير تذكير',
        body: 'نص',
        createdAt: DateTime(2026, 12, 27),
        updatedAt: DateTime(2026, 12, 27),
      ),
    );

    final notes = await repository.watchReminders().first;
    final rows = mergeCalendarReminders(
      const <CalendarEvent>[],
      const [],
      DateTime(2026, 12),
      DateTime(2027, 1),
      notes: notes,
    );
    expect(rows.single.id, '${noteReminderPrefix}n1');
    expect(rows.single.title, 'اتصل بالبنك');
    expect(rows.single.startsAt, DateTime(2026, 12, 28, 10, 30));
  });
}
