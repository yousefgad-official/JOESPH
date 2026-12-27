import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  test('a tag filter shows only the notes carrying that tag', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftNoteRepository(db);
    final now = DateTime(2026, 12, 27);
    await repository.save(
      Note(
        id: 'a',
        title: 'بالبطاقة',
        body: 'نص',
        tags: const ['بنك'],
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repository.save(
      Note(
        id: 'b',
        title: 'من غير بطاقة',
        body: 'نص',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final all = await repository.watch().first;
    expect(all.length, 2);
    final tagged = await repository.watch(tag: 'بنك').first;
    expect(tagged.map((n) => n.id), ['a']);
  });

  test('a note keeps the colour the user gave it', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftNoteRepository(db);
    final now = DateTime(2026, 12, 27);
    await repository.save(
      Note(
        id: 'c',
        title: 'ملونة',
        body: 'نص',
        colorHex: '#F2C94C',
        createdAt: now,
        updatedAt: now,
      ),
    );
    expect((await repository.watch().first).single.colorHex, '#F2C94C');
  });
}
