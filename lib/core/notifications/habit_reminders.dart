import '../../domain/models/habit.dart';
import 'notification_service.dart' show NotificationKind, stableNotificationId;
import 'reminder_scheduler.dart';

int habitReminderId(String habitId) => stableNotificationId('habit:$habitId');

/// One daily alert per habit that has a time. A habit with no time, or an
/// archived one, has its alert cancelled: the reminder follows the habit.
class HabitReminders {
  const HabitReminders(this._scheduler);

  final ReminderScheduler _scheduler;

  Future<void> sync(
    List<Habit> habits, {
    required String Function(Habit habit) message,
  }) async {
    for (final habit in habits) {
      final id = habitReminderId(habit.id);
      final minutes = habit.reminderMinutes;
      if (habit.archived || minutes == null) {
        await _scheduler.cancel(id);
        continue;
      }
      await _scheduler.scheduleDaily(
        id: id,
        title: habit.name,
        body: message(habit),
        hour: minutes ~/ 60,
        minute: minutes % 60,
        kind: NotificationKind.habit,
      );
    }
  }

  Future<void> cancelFor(Habit habit) async {
    await _scheduler.cancel(habitReminderId(habit.id));
  }
}
