import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// What the device currently allows. Shown in the reminder reliability panel so
/// the user can see why an alert might not ring, instead of guessing.
class ReminderPermissions {
  const ReminderPermissions({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;

  bool get ready => notificationsGranted && exactAlarmsGranted;
}

/// Deterministic notification id, so re-saving an event replaces its own alert
/// instead of stacking a second one.
int stableNotificationId(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}

/// Local reminders only. Nothing leaves the device: the operating system holds
/// the schedule.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'joesph_reminders';
  static const String _channelName = 'JOESPH reminders';
  static const String _channelDescription = 'Event and task alerts';

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Keeping the default zone is better than crashing on an unknown name.
    }

    const android = AndroidInitializationSettings('@drawable/ic_notification');
    const windows = WindowsInitializationSettings(
      appName: 'JOESPH',
      appUserModelId: 'YoussefGad.JOESPH.App',
      guid: 'a7c1f2e4-8b3d-4c6a-9e2f-1d5b7c9a3e60',
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: android,
        windows: windows,
      ),
    );
    _initialized = true;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      defaultTargetPlatform == TargetPlatform.android
      ? _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
      : null;

  static Future<ReminderPermissions> check() async {
    if (!Platform.isAndroid) {
      // Windows has no runtime permission for toasts.
      return const ReminderPermissions(
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );
    }
    final android = _android;
    final notifications = await android?.areNotificationsEnabled() ?? false;
    final exact = await android?.canScheduleExactNotifications() ?? false;
    return ReminderPermissions(
      notificationsGranted: notifications,
      exactAlarmsGranted: exact,
    );
  }

  /// Asks for whatever is missing, then reports the state.
  static Future<ReminderPermissions> request() async {
    if (Platform.isAndroid) {
      final android = _android;
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    }
    return check();
  }

  static Future<void> scheduleEventReminder({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    await initialize();
    final scheduled = tz.TZDateTime.from(when, tz.local);
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;

    final permissions = await check();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          icon: '@drawable/ic_notification',
          importance: Importance.max,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      ),
      androidScheduleMode: permissions.exactAlarmsGranted
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// A reminder that repeats at the same clock time every day, for a dose the
  /// user takes at that time. Saving it again with the same id replaces it.
  static Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await initialize();
    final permissions = await check();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _nextInstanceOf(hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          icon: '@drawable/ic_notification',
          importance: Importance.max,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      ),
      androidScheduleMode: permissions.exactAlarmsGranted
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// The next time the clock shows [hour]:[minute], today or tomorrow.
  static tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    final today = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (today.isAfter(now)) return today;
    return tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
  }

  /// Posts an alert right away. Used by the on-device proof, and useful for
  /// anything the app needs to tell the user while it is open.
  static Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          icon: '@drawable/ic_notification',
          importance: Importance.max,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      ),
    );
  }

  /// How many reminders the operating system is currently holding for us.
  static Future<int> pendingCount() async {
    await initialize();
    final pending = await _plugin.pendingNotificationRequests();
    return pending.length;
  }

  static Future<void> cancel(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }
}
