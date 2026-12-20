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

/// One channel per kind of alert.
///
/// Android groups notifications by channel and the user silences them one
/// channel at a time, so medicine reminders, prayer times and the rest must not
/// share a single channel: muting one kind used to mute every kind. The channel
/// name is fixed the first time a channel is created, which is why it lives
/// here in one place.
enum NotificationKind {
  medication(
    channelId: 'joesph_medication',
    channelName: 'مواعيد الدواء',
    channelDescription: 'تنبيه بموعد جرعة دواء حددتها',
  ),
  prayer(
    channelId: 'joesph_prayer',
    channelName: 'مواقيت الصلاة',
    channelDescription: 'تنبيه بدخول وقت الصلاة',
  ),
  adhkar(
    channelId: 'joesph_adhkar',
    channelName: 'أذكار الصباح والمساء',
    channelDescription: 'تنبيه بوقت أذكار الصباح والمساء',
  ),
  habit(
    channelId: 'joesph_habit',
    channelName: 'العادات',
    channelDescription: 'تنبيه بعادة حددت لها وقتًا',
  ),
  event(
    channelId: 'joesph_event',
    channelName: 'المواعيد',
    channelDescription: 'تنبيه بموعد في التقويم',
  ),
  finance(
    channelId: 'joesph_finance',
    channelName: 'تنبيهات المال',
    channelDescription: 'تنبيه بتجاوز ميزانية أو بفاتورة مستحقة',
  );

  const NotificationKind({
    required this.channelId,
    required this.channelName,
    required this.channelDescription,
  });

  final String channelId;
  final String channelName;
  final String channelDescription;

  AndroidNotificationDetails get androidDetails => AndroidNotificationDetails(
    channelId,
    channelName,
    channelDescription: channelDescription,
    icon: '@drawable/ic_notification',
    importance: Importance.max,
    priority: Priority.high,
  );
}

/// Local reminders only. Nothing leaves the device: the operating system holds
/// the schedule.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  /// Set when the platform refused to set notifications up, so the reminder
  /// panel can say why instead of the app failing to open.
  static Object? initializationError;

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
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: android,
          windows: windows,
        ),
      );
      _initialized = true;
      initializationError = null;
    } catch (error) {
      // Reminders are one feature; the app opening is every feature. A build
      // whose notification icon was stripped by the release resource shrinker
      // threw invalid_icon right here, before the first frame, and the app
      // never drew a screen. The failure is kept so the reminder panel can
      // report it.
      initializationError = error;
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      defaultTargetPlatform == TargetPlatform.android
      ? _plugin
            .resolvePlatformSpecificImplementation<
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

  /// Requests only runtime notification permission. First-run consent must not
  /// also ask for exact-alarm access, which is a separate Android setting.
  static Future<ReminderPermissions> requestNotificationsOnly() async {
    if (Platform.isAndroid) {
      await initialize();
      await _android?.requestNotificationsPermission();
    }
    return check();
  }

  /// Opens this app's notification-specific system settings page.
  static Future<bool> openNotificationSettings() async {
    if (!Platform.isAndroid) return false;
    await initialize();
    return await _plugin.openAppNotificationSettings() ?? false;
  }

  static Future<void> scheduleEventReminder({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    NotificationKind kind = NotificationKind.event,
  }) async {
    await initialize();
    if (!_initialized) return;
    final scheduled = tz.TZDateTime.from(when, tz.local);
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;

    final permissions = await check();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: kind.androidDetails,
        windows: const WindowsNotificationDetails(),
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
    NotificationKind kind = NotificationKind.medication,
  }) async {
    await initialize();
    if (!_initialized) return;
    final permissions = await check();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _nextInstanceOf(hour, minute),
      notificationDetails: NotificationDetails(
        android: kind.androidDetails,
        windows: const WindowsNotificationDetails(),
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
    NotificationKind kind = NotificationKind.event,
  }) async {
    await initialize();
    if (!_initialized) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: kind.androidDetails,
        windows: const WindowsNotificationDetails(),
      ),
    );
  }

  /// How many reminders the operating system is currently holding for us.
  static Future<int> pendingCount() async {
    await initialize();
    if (!_initialized) return 0;
    final pending = await _plugin.pendingNotificationRequests();
    return pending.length;
  }

  static Future<void> cancel(int id) async {
    await initialize();
    if (!_initialized) return;
    await _plugin.cancel(id: id);
  }
}
