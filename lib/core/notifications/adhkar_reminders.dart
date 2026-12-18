import 'notification_service.dart' show NotificationKind, stableNotificationId;
import 'reminder_scheduler.dart';

/// The two adhkar times the app reminds about, in minutes after midnight. They
/// follow the sun loosely: the morning adhkar after dawn, the evening ones
/// after the afternoon. A user's city moves these by a few minutes, which is
/// why the app says the times are a reminder rather than a religious ruling.
const adhkarMorningMinutes = 6 * 60;
const adhkarEveningMinutes = 18 * 60;

int adhkarReminderId(String period) =>
    stableNotificationId('adhkar:$period');

/// Morning and evening adhkar as two daily alerts, one per period.
class AdhkarReminders {
  const AdhkarReminders(this._scheduler);

  final ReminderScheduler _scheduler;

  Future<void> sync({
    required bool enabled,
    required String Function(String period) title,
    required String Function(String period) message,
  }) async {
    final periods = <String, int>{
      'morning': adhkarMorningMinutes,
      'evening': adhkarEveningMinutes,
    };
    for (final entry in periods.entries) {
      final id = adhkarReminderId(entry.key);
      if (!enabled) {
        await _scheduler.cancel(id);
        continue;
      }
      await _scheduler.scheduleDaily(
        id: id,
        title: title(entry.key),
        body: message(entry.key),
        hour: entry.value ~/ 60,
        minute: entry.value % 60,
        kind: NotificationKind.adhkar,
      );
    }
  }
}
