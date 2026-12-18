import 'package:joesph/core/notifications/notification_service.dart';
import 'package:joesph/core/notifications/reminder_scheduler.dart';

/// One call the app made to the operating system's alarm store.
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.when,
    required this.daily,
  });

  final int id;
  final String title;
  final String body;
  final NotificationKind kind;
  final DateTime when;
  final bool daily;

  int get hour => when.hour;
  int get minute => when.minute;
}

/// Stands in for the device so the rules can be checked without the plugin.
class FakeReminderScheduler implements ReminderScheduler {
  final List<ScheduledReminder> scheduled = <ScheduledReminder>[];
  final List<int> cancelled = <int>[];

  List<NotificationKind> get kinds =>
      scheduled.map((reminder) => reminder.kind).toList();

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required NotificationKind kind,
  }) async {
    scheduled.add(
      ScheduledReminder(
        id: id,
        title: title,
        body: body,
        kind: kind,
        when: DateTime(2000, 1, 1, hour, minute),
        daily: true,
      ),
    );
  }

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationKind kind,
  }) async {
    scheduled.add(
      ScheduledReminder(
        id: id,
        title: title,
        body: body,
        kind: kind,
        when: when,
        daily: false,
      ),
    );
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}
