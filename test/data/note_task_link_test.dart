import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';

/// A note can be tied to the tasks it belongs to.
void main() {
  late AppDatabase db;
  late DriftNoteRepository repository;

  final now = DateTime(2026, 12, 27, 0, 30);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftNoteRepository(db);
    for (final id in ['n1', 'n2']) {
      await repository.save(
        Note(id: id, title: id, body: '', createdAt: now, updatedAt: now),
      );
    }
    // Tasks the links point at: the table has a foreign key to them.
    for (final id in ['t1', 't2']) {
      await db.customStatement(
        "INSERT INTO tasks (id, title, priority, status, created_at, updated_at) "
        "VALUES ('$id', '$id', 'normal', 'open', ${now.millisecondsSinceEpoch}, ${now.millisecondsSinceEpoch})",
      );
    }
  });

  tearDown(() => db.close());

  test('a linked task comes back on that note only', () async {
    await repository.linkTask('n1', 't1');
    expect(await repository.watchTaskIds('n1').first, ['t1']);
    expect(await repository.watchTaskIds('n2').first, isEmpty);
  });

  test('linking the same task twice keeps one link', () async {
    await repository.linkTask('n1', 't1');
    await repository.linkTask('n1', 't1');
    expect(await repository.watchTaskIds('n1').first, ['t1']);
  });

  test('unlinking drops just that link', () async {
    await repository.linkTask('n1', 't1');
    await repository.linkTask('n1', 't2');
    await repository.unlinkTask('n1', 't1');
    expect(await repository.watchTaskIds('n1').first, ['t2']);
  });

  test('deleting a note for good takes its links with it', () async {
    await repository.linkTask('n1', 't1');
    await repository.deletePermanently('n1');
    expect(await repository.watchTaskIds('n1').first, isEmpty);
  });
}
