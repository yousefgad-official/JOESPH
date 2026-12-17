import 'dart:io';

import '../../core/backup/auto_backup.dart';
import '../../domain/repositories/settings_repository.dart';
import '../db/app_database.dart';
import 'backup_service.dart';

/// Decides whether an automatic backup is owed, writes it, and remembers when.
class AutoBackupRunner {
  const AutoBackupRunner._();

  static Future<File?> runIfDue({
    required AppDatabase db,
    required SettingsRepository settingsRepository,
    required Directory directory,
    required String appVersion,
    DateTime? now,
    String? password,
  }) async {
    final settings = await settingsRepository.read();
    if (!settings.autoBackupEnabled) return null;
    final moment = now ?? DateTime.now();
    if (!AutoBackup.isDue(
      now: moment,
      last: settings.lastAutoBackupAt,
      everyDays: settings.autoBackupEveryDays,
    )) {
      return null;
    }
    final file = await AutoBackup.run(
      service: BackupService(db),
      directory: directory,
      appVersion: appVersion,
      password: password,
    );
    if (file == null) return null;
    await settingsRepository.write(
      settings.copyWith(lastAutoBackupAt: moment),
    );
    return file;
  }
}
