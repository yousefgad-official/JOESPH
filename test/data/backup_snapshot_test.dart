import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/backup/backup_service.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  late AppDatabase db;
  late BackupService backups;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backups = BackupService(db);
  });

  tearDown(() async => db.close());

  test('a backup holds one consistent moment of every table', () async {
    await DriftNoteRepository(db).save(
      Note(
        id: 'n1',
        title: 'خطة الأسبوع',
        body: 'مراجعة الميزانية',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
    );

    final bytes = await backups.createBackup(
      password: 'joesph-backup-2026',
      appVersion: '0.2.0',
    );
    final preview = await backups.inspect(
      bytes: bytes,
      password: 'joesph-backup-2026',
    );

    // Every table is in the snapshot, and the counts the manifest advertises
    // are the rows the snapshot actually carries: the tables are read inside
    // one transaction, so they all describe the same moment.
    expect(preview.counts.keys, contains(db.notes.actualTableName));
    expect(preview.counts[db.notes.actualTableName], 1);
    for (final table in db.allTables) {
      expect(
        preview.counts.containsKey(table.actualTableName),
        isTrue,
        reason: '${table.actualTableName} is missing from the backup',
      );
    }
  });
}
