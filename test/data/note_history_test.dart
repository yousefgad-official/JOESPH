import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  test('an earlier state is kept, and putting it back works', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftNoteRepository(db);
    final now = DateTime(2026, 12, 27);
    await repository.save(
      Note(
        id: 'n1',
        title: 'الأول',
        body: 'النص الأول',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await repository.saveVersion(
      Note(
        id: 'n1',
        title: 'الأول',
        body: 'النص الأول',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repository.save(
      Note(
        id: 'n1',
        title: 'التاني',
        body: 'النص التاني',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final versions = await repository.watchVersions('n1').first;
    expect(versions.length, 1);
    expect(versions.single.body, 'النص الأول');

    await repository.restoreVersion('n1', versions.single);
    final restored = await repository.findById('n1');
    expect(restored!.title, 'الأول');
    expect(restored.body, 'النص الأول');
  });

  test('the same words are not kept twice', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftNoteRepository(db);
    final now = DateTime(2026, 12, 27);
    final note = Note(
      id: 'n2',
      title: 'ثابت',
      body: 'نفس النص',
      createdAt: now,
      updatedAt: now,
    );
    await repository.save(note);
    await repository.saveVersion(note);
    await repository.saveVersion(note);
    expect((await repository.watchVersions('n2').first).length, 1);
  });
}
