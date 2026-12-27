import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  test('a note keeps its formatting beside its plain words', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftNoteRepository(db);
    const delta =
        '[{"insert":"خطة "},{"insert":"الأسبوع","attributes":{"bold":true}},'
        '{"insert":"\\n"}]';

    await repository.save(
      Note(
        id: 'n1',
        title: 'خطة',
        body: 'خطة الأسبوع',
        bodyDelta: delta,
        createdAt: DateTime(2026, 12, 27),
        updatedAt: DateTime(2026, 12, 27),
      ),
    );

    final loaded = (await repository.watch().first).single;
    expect(loaded.bodyDelta, delta);
    expect(loaded.body, 'خطة الأسبوع');

    // The search and the previews read the plain words, never the markup.
    final found = await repository.watch(query: 'الأسبوع').first;
    expect(found.single.id, 'n1');
    expect(loaded.preview.contains('{'), isFalse);
  });
}
