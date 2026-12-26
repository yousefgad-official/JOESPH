import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/notifications/adhkar_reminders.dart';
import 'package:joesph/core/notifications/notification_service.dart';

import 'fake_reminder_scheduler.dart';

/// Two alerts a day: the morning adhkar and the evening ones.
void main() {
  late FakeReminderScheduler scheduler;

  setUp(() => scheduler = FakeReminderScheduler());

  Future<void> sync({bool enabled = true}) =>
      AdhkarReminders(scheduler).sync(
        enabled: enabled,
        title: (period) => period,
        message: (period) => 'وقت أذكار $period',
      );

  test('the morning and the evening each get a daily alert', () async {
    await sync();

    expect(scheduler.scheduled, hasLength(2));
    expect(
      scheduler.scheduled.every((reminder) => reminder.daily),
      isTrue,
      reason: 'adhkar are a daily habit, so the alarm repeats every day',
    );
    expect(
      scheduler.scheduled.every(
        (reminder) => reminder.kind == NotificationKind.adhkar,
      ),
      isTrue,
    );
    expect(
      scheduler.scheduled.map((reminder) => reminder.id).toSet(),
      hasLength(2),
    );

    final morning = scheduler.scheduled.firstWhere(
      (reminder) => reminder.id == adhkarReminderId('morning'),
    );
    expect(morning.hour, adhkarMorningMinutes ~/ 60);
    expect(morning.minute, adhkarMorningMinutes % 60);

    final evening = scheduler.scheduled.firstWhere(
      (reminder) => reminder.id == adhkarReminderId('evening'),
    );
    expect(evening.hour, adhkarEveningMinutes ~/ 60);
    expect(evening.minute, adhkarEveningMinutes % 60);
  });

  test('turning them off clears both', () async {
    await sync(enabled: false);

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, hasLength(2));
  });
}
