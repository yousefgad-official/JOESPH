import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:media_kit/media_kit.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/db/app_database.dart';
import 'core/brand/brand.dart';
import 'core/backup/auto_backup_folder.dart';
import 'core/l10n/app_strings.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/reminder_resync.dart';
import 'core/notifications/reminder_scheduler.dart';
import 'data/backup/auto_backup_runner.dart';
import 'data/repositories/drift_category_repository.dart';
import 'data/repositories/drift_habit_repository.dart';
import 'data/repositories/drift_medication_repository.dart';
import 'data/repositories/drift_settings_repository.dart';

Future<void> main([List<String> args = const <String>[]]) async {
  WidgetsFlutterBinding.ensureInitialized();
  // The Windows build cannot be driven by an integration test the way the
  // emulator can, so the release job starts it once with this flag to prove a
  // real system notification appears. It posts one toast and exits.
  if (args.contains('--proof-toast')) {
    await NotificationService.initialize();
    await NotificationService.showNow(
      id: 990200,
      title: 'JOESPH',
      body: 'إشعار ويندوز: التذكيرات بتشتغل على الجهاز',
      kind: NotificationKind.event,
    );
    await Future<void>.delayed(const Duration(seconds: 15));
    return;
  }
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

  // The reminders are held by the operating system and outlive the app. A
  // launch is when a course that ended gets cancelled, when the coming week of
  // prayer times is worked out, and when alarms lost with a reinstall come
  // back. The operating system keeps what it already holds across a reboot;
  // this is the top-up.
  try {
    final settings = await DriftSettingsRepository(database).read();
    await ReminderSync(const DeviceReminderScheduler()).syncAll(
      settings: settings,
      medications: await DriftMedicationRepository(
        database,
      ).watchMedications().first,
      habits: await DriftHabitRepository(database).watchHabits().first,
      strings: AppStrings(Locale(settings.languageCode)),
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
