import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/backup/backup_crypto.dart';
import 'package:joesph/data/backup/backup_service.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  Future<void> seed(AppDatabase target) async {
    final now = DateTime(2026, 12, 17, 10);
    await DriftAccountRepository(target).save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        currency: 'EGP',
        openingBalanceMinor: 500000,
        archived: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await DriftNoteRepository(target).save(
      Note(
        id: 'note-1',
        title: 'خطة الأسبوع',
        body: 'مراجعة الميزانية',
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  test('a backup round-trips the database exactly', () async {
    await seed(db);
    final service = BackupService(db);
    final bytes = await service.createBackup(
      password: 'كلمة سر قوية',
      appVersion: '0.2.0',
      iterations: 1000,
    );

    await db.customStatement('DELETE FROM accounts');
    await db.customStatement('DELETE FROM notes');
    expect(await DriftAccountRepository(db).getAccounts(), isEmpty);

    final preview =
        await service.restore(bytes: bytes, password: 'كلمة سر قوية');
    expect(preview.appVersion, '0.2.0');
    expect(preview.totalRows, greaterThan(0));

    final accounts = await DriftAccountRepository(db).getAccounts();
    expect(accounts.single.name, 'المحفظة');
    expect(accounts.single.openingBalanceMinor, 500000);
    final notes = await db.select(db.notes).get();
    expect(notes.single.title, 'خطة الأسبوع');
  });

  test('the wrong password does not open a backup', () async {
    await seed(db);
    final service = BackupService(db);
    final bytes = await service.createBackup(
      password: 'correct horse',
      appVersion: '0.2.0',
      iterations: 1000,
    );

    await expectLater(
      service.restore(bytes: bytes, password: 'wrong horse'),
      throwsA(anything),
    );
    expect((await DriftAccountRepository(db).getAccounts()).length, 1);
  });

  test('a file that is not a backup is refused', () {
    final junk = Uint8List.fromList(List<int>.generate(200, (i) => i));
    expect(
      () => decryptBackup(junk, 'anything'),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('the encrypted bytes do not contain the plaintext', () async {
    await seed(db);
    final service = BackupService(db);
    final bytes = await service.createBackup(
      password: 'secret',
      appVersion: '0.2.0',
      iterations: 1000,
    );
    final asText = String.fromCharCodes(bytes);
    expect(asText.contains('خطة الأسبوع'), isFalse);
    expect(asText.contains('JOESPHBK'), isTrue);
  });

  test('the header records the work factor', () async {
    final service = BackupService(db);
    final bytes = await service.createBackup(
      password: 'x',
      appVersion: '0.2.0',
      iterations: 1000,
    );
    expect(readBackupHeader(bytes).iterations, 1000);
  });

  test('the JSON copy carries the same rows and restores them', () async {
    await seed(db);
    final service = BackupService(db);
    final exported = await service.exportJson(appVersion: '0.2.0');
    final preview = await service.inspectJson(bytes: exported);
    expect(preview.manifest['format'], BackupService.jsonFormatName);
    expect(preview.counts['accounts'], 1);

    // Wipe, then bring it back from the JSON copy alone.
    await db.customStatement('DELETE FROM "accounts"');
    final restored = await service.restoreJson(bytes: exported);
    expect(restored.counts['accounts'], 1);
    final rows = await db.customSelect('SELECT name FROM accounts').get();
    expect(rows.single.data['name'], 'المحفظة');
  });

  test('a JSON file that is not ours is refused', () async {
    final service = BackupService(db);
    await expectLater(
      service.inspectJson(
        bytes: Uint8List.fromList('{"hello": true}'.codeUnits),
      ),
      throwsA(isA<BackupFormatException>()),
    );
    await expectLater(
      service.inspectJson(bytes: Uint8List.fromList('not json'.codeUnits)),
      throwsA(isA<BackupFormatException>()),
    );
  });
}
