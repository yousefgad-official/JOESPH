import 'notification_service.dart';

/// The scheduling calls the app makes, behind an interface so the rules can be
/// tested without the notification plugin and without a device.
abstract class ReminderScheduler {
  /// A reminder that repeats at the same clock time every day.
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required NotificationKind kind,
  });

  /// A reminder for one moment: a prayer time, a calendar event. Prayer times
  /// move with the sun, so they cannot be a fixed clock time.
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationKind kind,
  });

  Future<void> cancel(int id);
}

/// The real one: the operating system's own alarm store.
class DeviceReminderScheduler implements ReminderScheduler {
  const DeviceReminderScheduler();

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required NotificationKind kind,
  }) => NotificationService.scheduleDailyReminder(
    id: id,
    title: title,
    body: body,
    hour: hour,
    minute: minute,
    kind: kind,
  );

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationKind kind,
  }) => NotificationService.scheduleEventReminder(
    id: id,
    title: title,
    body: body,
    when: when,
    kind: kind,
  );

  @override
  Future<void> cancel(int id) => NotificationService.cancel(id);
}
