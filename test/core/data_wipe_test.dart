import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
import 'package:joesph/core/backup/auto_backup.dart';
import 'package:joesph/core/settings/data_wipe.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';

void main() {
  // The wipe also clears the automatic-backup password, which lives in the
  // platform keystore: that call needs the binding the app has at runtime.
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late DriftSettingsRepository settings;
  late InMemoryAssistantKeyStore keys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
    keys = InMemoryAssistantKeyStore();
  });

  tearDown(() async => db.close());

  test('deleting everything takes the assistant key with it', () async {
    await keys.write('sk-live-key');
    await settings.write(
      const AppSettings(autoBackupEnabled: true, autoBackupPath: '/backups'),
    );

    await DataWipe(settings, keys).run();

    expect(
      await keys.read(),
      isEmpty,
      reason: 'the key lives in the keystore, so the database wipe misses it',
    );

    // The automatic backup password is cleared too, so the app keeps no
    // credential for a database it just emptied.
    expect(await AutoBackup.readPassword(), isNull);

    final after = await settings.read();
    expect(
      after.autoBackupEnabled,
      isFalse,
      reason:
          'a scheduled backup left on would overwrite good copies with the '
          'empty database',
    );
    expect(after.autoBackupPath, isNull);
    expect(after.lastAutoBackupAt, isNull);
  });
}
