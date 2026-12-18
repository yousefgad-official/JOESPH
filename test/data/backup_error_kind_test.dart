import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/backup/backup_crypto.dart';
import 'package:joesph/data/backup/backup_service.dart';
import 'package:joesph/data/db/app_database.dart';

/// The restore screen used to say "wrong password" whatever happened.
void main() {
  late AppDatabase db;
  late BackupService backups;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backups = BackupService(db);
  });

  tearDown(() async => db.close());

  Future<BackupFormatException> failure(Future<void> Function() action) async {
    try {
      await action();
    } on BackupFormatException catch (error) {
      return error;
    }
    fail('the restore was expected to fail');
  }

  test('a damaged file is not reported as a wrong password', () async {
    final error = await failure(
      () => backups.restore(
        bytes: Uint8List.fromList(List<int>.filled(64, 7)),
        password: 'joesph-backup-2026',
      ),
    );
    expect(error.problem, BackupProblem.corrupt);
  });

  test('a file from a newer format says so', () async {
    final bytes = await backups.createBackup(
      password: 'joesph-backup-2026',
      appVersion: '0.2.0',
    );
    // The version byte sits right after the eight magic bytes.
    final newer = Uint8List.fromList(bytes);
    newer[8] = 9;

    final error = await failure(
      () => backups.restore(bytes: newer, password: 'joesph-backup-2026'),
    );
    expect(error.problem, BackupProblem.newerFormat);
  });

  test('a wrong password is still a wrong password', () async {
    final bytes = await backups.createBackup(
      password: 'joesph-backup-2026',
      appVersion: '0.2.0',
    );
    final error = await failure(
      () => backups.restore(bytes: bytes, password: 'not-the-password'),
    );
    expect(error.problem, BackupProblem.wrongPassword);
  });
}
