import '../../core/prayer/prayer_times.dart';
import 'notification_service.dart' show NotificationKind, stableNotificationId;
import 'reminder_scheduler.dart';

/// The prayer names the app schedules, in order, with the key each one shows.
class PrayerSlot {
  const PrayerSlot(this.name, this.label);

  final String name;
  final String label;
}

const prayerSlots = <PrayerSlot>[
  PrayerSlot('fajr', 'fajr'),
  PrayerSlot('dhuhr', 'dhuhr'),
  PrayerSlot('asr', 'asr'),
  PrayerSlot('maghrib', 'maghrib'),
  PrayerSlot('isha', 'isha'),
];

/// The reminder held for one prayer on one day. Stable per day, so opening the
/// app again replaces that day's alert instead of stacking a second one.
int prayerReminderId(String prayer, DateTime day) => stableNotificationId(
  'prayer:$prayer:${day.year}-${day.month}-${day.day}',
);

/// How many days ahead the app keeps prayer alerts with the operating system.
/// Prayer times move every day, so they are handed over one day at a time and
/// topped up on every launch.
const prayerReminderDays = 7;

/// Turns prayer times into the alarms the device holds.
///
/// The times are calculated on the device from the sun's position for the
/// user's own city, which is the only way a phone can know them without a
/// network. A time already gone is skipped: the app does not fire a reminder
/// for a prayer that has started.
class PrayerReminders {
  const PrayerReminders(this._scheduler);

  final ReminderScheduler _scheduler;

  Future<void> sync({
    required bool enabled,
    required double latitude,
    required double longitude,
    required Duration utcOffset,
    /// The offset to use for one of the days ahead, when it differs from
    /// [utcOffset]. A week of alarms crosses a daylight-saving change twice a
    /// year, and an hour handed over for every day puts every prayer after the
    /// change an hour out.
    Duration Function(DateTime day)? offsetFor,
    PrayerMethod method = PrayerMethod.egyptian,
    required String title,
    required String Function(PrayerSlot slot) message,
    DateTime? now,
    int days = prayerReminderDays,
  }) async {
    final start = now ?? DateTime.now();
    for (var offset = 0; offset < days; offset++) {
      final day = DateTime(start.year, start.month, start.day + offset);
      final times = computePrayerTimes(
        date: day,
        latitude: latitude,
        longitude: longitude,
        utcOffset: offsetFor?.call(day) ?? utcOffset,
        method: method,
      );
      final moments = <String, DateTime>{
        'fajr': times.fajr,
        'dhuhr': times.dhuhr,
        'asr': times.asr,
        'maghrib': times.maghrib,
        'isha': times.isha,
      };
      for (final slot in prayerSlots) {
        final id = prayerReminderId(slot.name, day);
        final when = moments[slot.name];
        if (!enabled || when == null || !when.isAfter(start)) {
          // Off, or already past: nothing should be waiting for it.
          await _scheduler.cancel(id);
          continue;
        }
        await _scheduler.scheduleOnce(
          id: id,
          title: title,
          body: message(slot),
          when: when,
          kind: NotificationKind.prayer,
        );
      }
    }
  }
}
