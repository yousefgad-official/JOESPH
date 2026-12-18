import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:media_kit/media_kit.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/db/app_database.dart';
import 'core/brand/brand.dart';
import 'core/backup/auto_backup_folder.dart';
import 'core/notifications/notification_service.dart';
import 'data/backup/auto_backup_runner.dart';
import 'data/repositories/drift_category_repository.dart';
import 'data/repositories/drift_settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The video player decodes locally; this loads its engine once.
  MediaKit.ensureInitialized();
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');
  await NotificationService.initialize();

  final database = AppDatabase.file();
  // Starter categories so the first transaction can be recorded immediately.
  await DriftCategoryRepository(database).ensureDefaults();

  // An automatic backup is written before the first frame, so it happens even
  // if the user closes the app straight away. A failure here never stops the
  // app from opening.
  try {
    // The same folder the settings screen shows and shares from. Deciding it in
    // two places is what made "share the latest backup" find nothing.
    final folder = await resolveAutoBackupFolder();
    await AutoBackupRunner.runIfDue(
      db: database,
      settingsRepository: DriftSettingsRepository(database),
      directory: folder.parent,
      appVersion: Brand.appVersion,
    );
  } catch (_) {
    // The screen shows the backup state; the app still opens.
  }

  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const JoesphApp(),
    ),
  );
}
