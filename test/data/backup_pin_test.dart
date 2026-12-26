import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/backup/backup_service.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';

/// The app lock is a credential, not a record. It guards one device, so a
/// backup file must not carry it and a restore must not install it.
void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
  });

  tearDown(() async => db.close());

  Future<void> setPin() => settings.write(
    const AppSettings(pinHash: 'hash-of-1234', pinSalt: 'salt-of-1234'),
  );

  Future<List<String>> settingKeys() async {
    final rows = await db.select(db.settingsEntries).get();
    return rows.map((row) => row.key).toList();
  }

  test('a backup leaves the app lock behind', () async {
    await setPin();
    expect(await settingKeys(), contains('lock_pin_hash'));

    final bytes = await BackupService(db).exportJson(appVersion: '0.2.1');
    final payload = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    final tables = payload['tables'] as Map<String, dynamic>;
    final rows = (tables['settings_entries'] as List).cast<Map>();

    final keys = rows.map((row) => row['key']).toSet();
    expect(
      keys,
      isNot(contains('lock_pin_hash')),
      reason: 'the PIN hash must not travel in a file that leaves the device',
    );
    expect(
      keys,
      isNot(contains('lock_pin_salt')),
      reason: 'the salt is half the credential; it must not travel either',
    );
    // Everything that is a preference still travels.
    expect(keys, contains('currency'));
    expect(keys, contains('language'));
  });

  test('a restore does not install a lock that came in the file', () async {
    // A backup written by an older build still carries the two rows.
    final now = DateTime(2026, 12, 19, 12).toUtc().toIso8601String();
    final payload = <String, Object?>{
      'manifest': {
        'format': BackupService.jsonFormatName,
        'formatVersion': 1,
        'appVersion': '0.2.0',
        'schemaVersion': db.schemaVersion,
        'createdAt': now,
      },
      'tables': {
        'settings_entries': [
          {'key': 'language', 'value': 'ar'},
          {'key': 'lock_pin_hash', 'value': 'hash-from-another-device'},
          {'key': 'lock_pin_salt', 'value': 'salt-from-another-device'},
        ],
      },
    };
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));

    await BackupService(db).restoreJson(bytes: bytes);

    final keys = await settingKeys();
    expect(keys, contains('language'));
    expect(
      keys,
      isNot(contains('lock_pin_hash')),
      reason:
          'restoring a file from another phone must not put a lock on this one',
    );
    expect(keys, isNot(contains('lock_pin_salt')));

    final restored = await settings.read();
    expect(restored.hasLock, isFalse);
  });
}
