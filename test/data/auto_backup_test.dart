import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/backup/auto_backup.dart';
import 'package:joesph/core/backup/backup_crypto.dart';
import 'package:joesph/data/backup/backup_service.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/account.dart';

void main() {
  test('a schedule that was never run is due', () {
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 17),
        last: null,
        everyDays: 3,
      ),
      isTrue,
    );
  });

  test('nothing is due before the interval passes', () {
    final last = DateTime(2026, 12, 17, 9);
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 19, 23),
        last: last,
        everyDays: 3,
      ),
      isFalse,
    );
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 20, 9),
        last: last,
        everyDays: 3,
      ),
      isTrue,
    );
  });

  test('a clock that moved backwards still writes a backup', () {
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 1),
        last: DateTime(2026, 12, 17),
        everyDays: 7,
      ),
      isTrue,
    );
  });

  test('an interval of zero means off, not every launch', () {
    expect(
      AutoBackup.isDue(now: DateTime(2026, 12, 17), last: null, everyDays: 0),
      isFalse,
    );
  });

  test('only the newest five automatic backups are kept', () async {
    final directory = await Directory.systemTemp.createTemp('joesph_auto');
    addTearDown(() => directory.delete(recursive: true));
    for (var index = 1; index <= 8; index++) {
      final name = 'auto-2026-12-${index.toString().padLeft(2, '0')}'
          'T10-00-00.joesph';
      await File('${directory.path}/$name').writeAsString('x');
    }
    await File('${directory.path}/keep-me.txt').writeAsString('not a backup');

    await AutoBackup.prune(directory);

    final left = await directory
        .list()
        .where((entity) => entity.path.endsWith('.joesph'))
        .length;
    expect(left, AutoBackup.keepFiles);
    expect(
      await File('${directory.path}/auto-2026-12-08T10-00-00.joesph').exists(),
      isTrue,
    );
    expect(
      await File('${directory.path}/auto-2026-12-01T10-00-00.joesph').exists(),
      isFalse,
    );
    expect(await File('${directory.path}/keep-me.txt').exists(), isTrue);
  });

  test('pruning keeps a backup the user took by hand', () async {
    final directory = await Directory.systemTemp.createTemp('joesph-prune');
    addTearDown(() => directory.delete(recursive: true));

    // Seven automatic backups and one the user saved here themselves.
    for (var index = 1; index <= 7; index++) {
      File('${directory.path}/auto-2026-12-${index.toString().padLeft(2, '0')}'
              'T10-00-00.joesph')
          .writeAsBytesSync([index]);
    }
    final manual = File('${directory.path}/joesph-backup-20261219-101500.joesph');
    manual.writeAsBytesSync([9, 9]);

    await AutoBackup.prune(directory);

    expect(
      manual.existsSync(),
      isTrue,
      reason:
          'prune deleted every .joesph in the folder, so an automatic backup '
          'made room by deleting the copy the user took by hand',
    );
    final remaining = directory
        .listSync()
        .whereType<File>()
        .map((file) => file.uri.pathSegments.last)
        .toList();
    expect(remaining.where((name) => name.startsWith('auto-')), hasLength(5));
  });

  test('a scheduled backup opens with its password after the data is gone', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await DriftCategoryRepository(db).ensureDefaults();
    final now = DateTime(2026, 12, 17, 10);
    await DriftAccountRepository(db).save(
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

    final directory = await Directory.systemTemp.createTemp('joesph_auto_run');
    addTearDown(() => directory.delete(recursive: true));

    const password = 'joesph-backup-2026';
    final file = await AutoBackup.run(
      service: BackupService(db),
      directory: directory,
      appVersion: '0.2.0',
      password: password,
    );
    expect(file, isNotNull);
    expect(await file!.exists(), isTrue);

    await db.customStatement('DELETE FROM "accounts"');
    final service = BackupService(db);
    final bytes = Uint8List.fromList(await file.readAsBytes());
    await service.restore(bytes: bytes, password: password);
    final rows = await db.customSelect('SELECT name FROM accounts').get();
    expect(rows.single.data['name'], 'المحفظة');

    await expectLater(
      service.inspect(bytes: bytes, password: 'not-the-password'),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('a write that fails leaves the copy it was replacing intact', () async {
    final directory = await Directory.systemTemp.createTemp('joesph-atomic');
    addTearDown(() => directory.delete(recursive: true));

    final target = File('${directory.path}/backup.joesph');
    await target.writeAsBytes([1, 1, 1]);
    // Make the temporary path impossible: a directory sits where it would go,
    // which is what a full disk or a killed process amounts to for the file.
    Directory('${target.path}.part').createSync();

    await expectLater(
      writeFileAtomically(target, [2, 2, 2]),
      throwsA(anything),
    );
    expect(
      await target.readAsBytes(),
      [1, 1, 1],
      reason:
          'the good copy is not touched until the new one is complete; a '
          'direct write truncates it first and leaves half a backup behind',
    );
  });

  test('two manual backups in the same minute are two files', () async {
    final directory = await Directory.systemTemp.createTemp('joesph-names');
    addTearDown(() => directory.delete(recursive: true));
    final stamp = DateTime(2026, 12, 19, 14, 5);

    final first = await writeBackupFile(
      bytes: Uint8List.fromList([1]),
      directory: directory,
      now: stamp,
    );
    final second = await writeBackupFile(
      bytes: Uint8List.fromList([2]),
      directory: directory,
      now: stamp,
    );

    expect(
      second.path,
      isNot(first.path),
      reason:
          'the name stopped at the minute, so the second backup wrote over '
          'the first one the user had just taken',
    );
    expect(await first.readAsBytes(), [1]);
    expect(await second.readAsBytes(), [2]);
  });

  test('a finished write leaves no temporary file behind', () async {
    final directory = await Directory.systemTemp.createTemp('joesph-atomic');
    addTearDown(() => directory.delete(recursive: true));

    final target = File('${directory.path}/backup.joesph');
    await writeFileAtomically(target, [9, 9, 9]);

    expect(await target.readAsBytes(), [9, 9, 9]);
    expect(
      File('${target.path}.part').existsSync(),
      isFalse,
      reason: 'the temporary file is renamed, not copied and forgotten',
    );
  });
}
