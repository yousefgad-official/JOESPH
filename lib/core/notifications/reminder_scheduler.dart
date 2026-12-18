import 'notification_service.dart';

/// The scheduling calls the app makes, behind an interface so the rules can be
/// tested without the notification plugin and without a device.
abstract class ReminderScheduler {
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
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
  }) => NotificationService.scheduleDailyReminder(
    id: id,
    title: title,
    body: body,
    hour: hour,
    minute: minute,
  );

  @override
  Future<void> cancel(int id) => NotificationService.cancel(id);
}
