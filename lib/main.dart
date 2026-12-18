import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:media_kit/media_kit.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/db/app_database.dart';
import 'core/brand/brand.dart';
import 'core/backup/auto_backup_folder.dart';
import 'core/notifications/medication_reminders.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/reminder_scheduler.dart';
import 'data/backup/auto_backup_runner.dart';
import 'data/repositories/drift_category_repository.dart';
import 'data/repositories/drift_medication_repository.dart';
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

  // The medicine alarms are held by the operating system and outlive the app,
  // so a launch is when a course that ended while it was closed gets cancelled.
  try {
    final medications = await DriftMedicationRepository(
      database,
    ).watchMedications().first;
    await MedicationReminders(const DeviceReminderScheduler()).sync(
      medications,
      message: (medication, slot) =>
          '${medication.name}'
          '${medication.dose == null ? '' : ' · ${medication.dose}'} · $slot',
    );
  } catch (_) {
    // A reminder that cannot be scheduled never stops the app from opening.
  }

  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const JoesphApp(),
    ),
  );
}
