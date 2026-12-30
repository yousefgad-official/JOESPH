import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import '../../data/backup/auto_backup_runner.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/drift_category_repository.dart';
import '../../data/repositories/drift_habit_repository.dart';
import '../../data/repositories/drift_medication_repository.dart';
import '../../data/repositories/drift_settings_repository.dart';
import '../backup/auto_backup_folder.dart';
import '../brand/brand.dart';
import '../l10n/app_strings.dart';
import '../l10n/keys.dart';
import '../notifications/notification_service.dart';
import '../notifications/reminder_resync.dart';
import '../notifications/reminder_scheduler.dart';
import '../theme/app_theme.dart';

/// The work that used to run before the first frame.
///
/// It runs after [runApp] now, and every step is guarded on its own. The
/// release build of 0.2.0 threw `invalid_icon` from the notification step here
/// and the app never drew a screen: the launch window stayed up, which reads as
/// a black screen with the app running. A service that fails or hangs now costs
/// its own feature and nothing else.
Future<void> runStartupTasks(AppDatabase database) async {
  // Starter categories so the first transaction can be recorded immediately.
  await _guard(
    'starter categories',
    () => DriftCategoryRepository(database).ensureDefaults(),
  );

  // The video player decodes locally; this loads its engine once.
  await _guard('video engine', () async => MediaKit.ensureInitialized());

  await _guard(
    'notifications',
    () => NotificationService.initialize().timeout(const Duration(seconds: 20)),
  );

  // An automatic backup is written as soon as the app has painted, so it
  // happens even if the user closes the app straight away.
  await _guard('automatic backup', () async {
    // The same folder the settings screen shows and shares from. Deciding it in
    // two places is what made "share the latest backup" find nothing.
    final folder = await resolveAutoBackupFolder();
    await AutoBackupRunner.runIfDue(
      db: database,
      settingsRepository: DriftSettingsRepository(database),
      directory: folder.parent,
      appVersion: Brand.appVersion,
    );
  });

  // The reminders are held by the operating system and outlive the app. A
  // launch is when a course that ended gets cancelled, when the coming week of
  // prayer times is worked out, and when alarms lost with a reinstall come
  // back. The operating system keeps what it already holds across a reboot;
  // this is the top-up.
  await _guard('reminders', () async {
    final settings = await DriftSettingsRepository(database).read();
    await ReminderSync(const DeviceReminderScheduler()).syncAll(
      settings: settings,
      medications: await DriftMedicationRepository(
        database,
      ).watchMedications().first,
      habits: await DriftHabitRepository(database).watchHabits().first,
      strings: AppStrings(Locale(settings.languageCode)),
    );
  });

  // The shortcut is put back last: it is the only step whose failure is a
  // missing convenience rather than a missing reminder.
  await _guard('quick add shortcut', () => _syncQuickAddShortcut(database));
}

/// Puts the quick-add shortcut back in the notification shade.
///
/// The shade keeps nothing across a reinstall, and a user can clear it, so the
/// shortcut is posted again on every launch while the switch is on. The settings
/// switch does the same thing the moment it is touched, so the two never
/// disagree.
Future<void> _syncQuickAddShortcut(AppDatabase database) async {
  final settings = await DriftSettingsRepository(database).read();
  if (!settings.quickAddNotification) {
    await NotificationService.hideQuickAddShortcut();
    return;
  }
  final strings = AppStrings(Locale(settings.languageCode));
  await NotificationService.showQuickAddShortcut(
    title: strings.t(L.quickAddNotificationTitle),
    body: strings.t(L.quickAddNotificationBody),
    actionLabel: strings.t(L.quickAddNotificationAction),
  );
}

Future<void> _guard(String label, Future<void> Function() step) async {
  try {
    await step();
  } catch (error) {
    // One service failing is not the app failing to open. The screen that owns
    // the service shows its own state; the rest of the app carries on.
    debugPrint('JOESPH startup: $label failed: $error');
  }
}

/// Shown when the app could not even open its database handle: a screen with
/// the reason on it, instead of a window that never paints.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Brand.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: _FailureBody(error: error),
    );
  }
}

class _FailureBody extends StatelessWidget {
  const _FailureBody({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/brand/app_icon.png',
                  width: 88,
                  height: 88,
                  filterQuality: FilterQuality.high,
                ),
                const SizedBox(height: 20),
                Text(
                  Brand.name,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'التطبيق ماقدرش يفتح',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'قافل ومحتاج إعادة تشغيل. لو اتكرر، ابعت الرسالة اللي تحت.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Text(
                    '$error',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
