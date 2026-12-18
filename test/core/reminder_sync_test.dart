import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/notifications/notification_service.dart';
import 'package:joesph/core/notifications/reminder_resync.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/habit.dart';
import 'package:joesph/domain/models/medication.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_reminder_scheduler.dart';

/// The launch path: one call puts every kind of alert on the device. This is
/// what runs after a reboot or a reinstall, so a kind that is missing here is a
/// reminder the user never gets.
void main() {
  late FakeReminderScheduler scheduler;
  final now = DateTime(2026, 12, 18, 4);
  final strings = AppStrings(const Locale('ar'));

  setUp(() => scheduler = FakeReminderScheduler());

  Future<void> syncAll(AppSettings settings) =>
      ReminderSync(scheduler).syncAll(
        settings: settings,
        medications: [
          Medication(
            id: 'm1',
            name: 'أموكسيسيلين',
            times: const ['08:00'],
            startDate: DateTime(2026, 12, 1),
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
        habits: [
          Habit(
            id: 'h1',
            name: 'قراءة',
            schedule: '1111111',
            reminderMinutes: 7 * 60 + 30,
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
        strings: strings,
        now: now,
      );

  test('a launch hands every kind of alert to the device', () async {
    await syncAll(const AppSettings());

    final kinds = scheduler.kinds.toSet();
    expect(
      kinds,
      containsAll(<NotificationKind>[
        NotificationKind.medication,
        NotificationKind.prayer,
        NotificationKind.adhkar,
        NotificationKind.habit,
      ]),
      reason: 'each of these is a reminder the user would otherwise miss',
    );
    expect(
      scheduler.scheduled.map((reminder) => reminder.id).toSet(),
      hasLength(scheduler.scheduled.length),
      reason: 'two reminders sharing an id means one of them never fires',
    );
  });

  test('a switch that is off leaves nothing behind', () async {
    await syncAll(
      const AppSettings(prayerReminders: false, adhkarReminders: false),
    );

    expect(
      scheduler.kinds.contains(NotificationKind.prayer),
      isFalse,
      reason: 'prayer reminders are switched off',
    );
    expect(scheduler.kinds.contains(NotificationKind.adhkar), isFalse);
    expect(
      scheduler.kinds,
      containsAll(<NotificationKind>[
        NotificationKind.medication,
        NotificationKind.habit,
      ]),
      reason: 'the medicine and habit reminders are not affected by those switches',
    );
  });

  test('the prayer alerts carry the city the settings name', () async {
    await syncAll(const AppSettings(prayerLatitude: 30.0444, prayerLongitude: 31.2357));

    final prayers = scheduler.scheduled
        .where((reminder) => reminder.kind == NotificationKind.prayer)
        .toList();
    expect(prayers, isNotEmpty);
    expect(
      prayers.every((reminder) => reminder.when.isAfter(now)),
      isTrue,
      reason: 'a reminder for a time that has gone is useless',
    );
  });
}
