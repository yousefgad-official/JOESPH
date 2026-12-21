import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/prayer/prayer_times.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/habit.dart';
import '../../domain/models/medication.dart';
import 'adhkar_reminders.dart';
import 'habit_reminders.dart';
import 'medication_reminders.dart';
import 'prayer_reminders.dart';
import 'reminder_scheduler.dart';

/// Everything the device should be holding, worked out in one place.
///
/// The operating system keeps these alarms across a reboot, but it can only
/// keep what was handed to it. Two things therefore have to run again on every
/// launch: prayer times, because they move every day and the app only holds a
/// week of them, and any reminder the user changed on another screen. Running
/// the whole set on launch is also what repairs the alarms after a reinstall.
class ReminderSync {
  const ReminderSync(this._scheduler);

  final ReminderScheduler _scheduler;

  Future<void> syncAll({
    required AppSettings settings,
    required List<Medication> medications,
    required List<Habit> habits,
    required AppStrings strings,
    DateTime? now,
  }) async {
    final start = now ?? DateTime.now();

    await MedicationReminders(_scheduler).sync(
      medications,
      now: start,
      message: (medication, slot) =>
          '${medication.name}'
          '${medication.dose == null ? '' : ' · ${medication.dose}'} · $slot',
    );

    await HabitReminders(_scheduler).sync(
      habits,
      message: (habit) =>
          '${strings.t(L.habitReminderBody)} · ${habit.name}',
    );

    await AdhkarReminders(_scheduler).sync(
      enabled: settings.adhkarReminders,
      title: (period) => period == 'morning'
          ? strings.t(L.adhkarMorning)
          : strings.t(L.adhkarEvening),
      message: (period) => period == 'morning'
          ? strings.t(L.adhkarMorningBody)
          : strings.t(L.adhkarEveningBody),
    );

    await PrayerReminders(_scheduler).sync(
      enabled: settings.prayerReminders,
      latitude: settings.prayerLatitude,
      longitude: settings.prayerLongitude,
      utcOffset: start.timeZoneOffset,
      // Each day's own offset, not today's: Egypt moved its clocks twice a
      // year again since 2023, and a week scheduled from today's offset rings
      // an hour out from the change onwards.
      offsetFor: (day) =>
          DateTime(day.year, day.month, day.day, 12).timeZoneOffset,
      method: PrayerMethod
          .all[settings.prayerMethodIndex.clamp(0, PrayerMethod.all.length - 1)],
      title: strings.t(L.prayerReminderTitle),
      message: (slot) =>
          '${strings.t(L.prayerReminderBody)} ${strings.t(slot.label)}',
      now: start,
    );
  }
}
