import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/notifications/habit_reminders.dart';
import 'package:joesph/core/notifications/notification_service.dart';
import 'package:joesph/domain/models/habit.dart';

import 'fake_reminder_scheduler.dart';

/// A habit with a time gets one alert a day at that time; a habit without one,
/// or an archived habit, has nothing waiting for it.
void main() {
  late FakeReminderScheduler scheduler;

  setUp(() => scheduler = FakeReminderScheduler());

  Habit habit({
    String id = 'h1',
    String name = 'قراءة',
    int? reminderMinutes,
    bool archived = false,
  }) => Habit(
    id: id,
    name: name,
    schedule: '1111111',
    reminderMinutes: reminderMinutes,
    archived: archived,
    createdAt: DateTime(2026, 12, 1),
  );

  Future<void> sync(List<Habit> habits) => HabitReminders(scheduler).sync(
    habits,
    message: (h) => 'وقت العادة · ${h.name}',
  );

  test('a habit with a time gets a daily alert at that time', () async {
    await sync([habit(reminderMinutes: 7 * 60 + 30)]);

    expect(scheduler.scheduled, hasLength(1));
    final reminder = scheduler.scheduled.single;
    expect(reminder.id, habitReminderId('h1'));
    expect(reminder.hour, 7);
    expect(reminder.minute, 30);
    expect(reminder.daily, isTrue);
    expect(reminder.kind, NotificationKind.habit);
  });

  test('a habit with no time has nothing waiting for it', () async {
    await sync([habit()]);

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, [habitReminderId('h1')]);
  });

  test('an archived habit stops reminding', () async {
    await sync([habit(reminderMinutes: 7 * 60, archived: true)]);

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, [habitReminderId('h1')]);
  });

  test('removing a habit cancels its alert', () async {
    await HabitReminders(scheduler).cancelFor(habit(reminderMinutes: 60));

    expect(scheduler.cancelled, [habitReminderId('h1')]);
  });
}
