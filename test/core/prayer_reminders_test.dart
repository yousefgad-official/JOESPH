import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/notifications/notification_service.dart';
import 'package:joesph/core/notifications/prayer_reminders.dart';
import 'package:joesph/core/prayer/prayer_times.dart';

import 'fake_reminder_scheduler.dart';

/// Prayer times move every day, so each prayer is handed to the operating
/// system as its own alarm for its own day, and the app tops the week up on
/// every launch.
void main() {
  late FakeReminderScheduler scheduler;

  setUp(() => scheduler = FakeReminderScheduler());

  Future<void> sync({
    bool enabled = true,
    required DateTime now,
    int days = 2,
  }) => PrayerReminders(scheduler).sync(
    enabled: enabled,
    latitude: 31.0409,
    longitude: 31.3785,
    utcOffset: const Duration(hours: 2),
    title: 'حان وقت الصلاة',
    message: (slot) => slot.name,
    now: now,
    days: days,
  );

  test('every prayer of the coming days gets its own alarm', () async {
    final now = DateTime(2026, 12, 18, 4);
    await sync(now: now);

    expect(scheduler.scheduled, hasLength(10), reason: 'five prayers, two days');
    expect(
      scheduler.scheduled.every(
        (reminder) => reminder.kind == NotificationKind.prayer,
      ),
      isTrue,
    );
    expect(
      scheduler.scheduled.map((reminder) => reminder.id).toSet(),
      hasLength(10),
      reason: 'two prayers must never share an id',
    );

    final firstDay = computePrayerTimes(
      date: DateTime(2026, 12, 18),
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: const Duration(hours: 2),
    );
    final fajr = scheduler.scheduled.firstWhere(
      (reminder) => reminder.id == prayerReminderId('fajr', now),
    );
    expect(fajr.when, firstDay.fajr);
    expect(fajr.daily, isFalse, reason: 'a prayer is one moment, not a clock');
  });

  test('a prayer whose time has gone does not ring', () async {
    // Late at night every prayer of today is behind us, so only tomorrow's
    // five are handed over.
    await sync(now: DateTime(2026, 12, 18, 23), days: 2);

    expect(scheduler.scheduled, hasLength(5));
    for (final reminder in scheduler.scheduled) {
      expect(reminder.when.day, 19);
    }
    expect(
      scheduler.cancelled,
      hasLength(5),
      reason: 'the ones that are behind us are cleared, not left ringing',
    );
  });

  test('turning prayer reminders off clears the alarms', () async {
    await sync(enabled: false, now: DateTime(2026, 12, 18, 4));

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, hasLength(10));
  });
  test("each day's alarms use that day's own offset", () async {
    // A week of alarms crosses the two daylight-saving changes Egypt made
    // again from 2023. Today's offset handed to every day would ring an hour
    // out from the change onwards.
    final now = DateTime(2026, 12, 18, 4);
    await PrayerReminders(scheduler).sync(
      enabled: true,
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: const Duration(hours: 2),
      offsetFor: (day) => Duration(hours: day.day == 19 ? 3 : 2),
      title: 'حان وقت الصلاة',
      message: (slot) => slot.name,
      now: now,
      days: 2,
    );

    final secondDay = computePrayerTimes(
      date: DateTime(2026, 12, 19),
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: const Duration(hours: 3),
    );
    final dhuhr = scheduler.scheduled.firstWhere(
      (reminder) =>
          reminder.id == prayerReminderId('dhuhr', DateTime(2026, 12, 19)),
    );
    expect(
      dhuhr.when,
      secondDay.dhuhr,
      reason: "the second day is worked out with the second day's offset",
    );
  });
}
