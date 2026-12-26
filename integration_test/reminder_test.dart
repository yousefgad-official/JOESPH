import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/core/notifications/notification_service.dart';

/// Proves the reminder path end to end on a real device: the app posts an alert
/// the shade screenshot can show, hands a future reminder to the operating
/// system, and finds it still registered there. The CI step photographs the
/// shade while this test keeps the app alive.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a scheduled reminder reaches the notification shade', (
    tester,
  ) async {
    await NotificationService.initialize();
    var permissions = await NotificationService.check();
    if (!permissions.notificationsGranted) {
      // Shows the system prompt; CI grants the permission from the shell while
      // this loop waits, which also covers the case where the dialog is up.
      await NotificationService.request();
    }
    for (var attempt = 0; attempt < 40; attempt++) {
      if (permissions.notificationsGranted) break;
      await Future<void>.delayed(const Duration(seconds: 1));
      permissions = await NotificationService.check();
    }
    expect(
      permissions.notificationsGranted,
      isTrue,
      reason: 'notification permission has to be granted for this proof',
    );

    // 1. One alert of every kind, posted now so the shade screenshot shows
    //    each of them on its own channel. A kind that is missing here is a
    //    reminder the user never sees.
    var id = 990000;
    for (final kind in NotificationKind.values) {
      await NotificationService.showNow(
        id: id++,
        title: kind.channelName,
        body: 'إشعار تجريبي على قناة ${kind.channelName}',
        kind: kind,
      );
    }

    // 2. A real reminder handed to the operating system for later. CI reads it
    //    back out of dumpsys alarm, which proves the OS is holding it.
    await NotificationService.scheduleEventReminder(
      id: 990001,
      title: 'JOESPH',
      body: 'موعد طبيب الأسنان',
      when: DateTime.now().add(const Duration(minutes: 10)),
    );

    // 3. The operating system is now holding that reminder. This is the part a
    //    screenshot cannot show.
    expect(
      await NotificationService.pendingCount(),
      greaterThan(0),
      reason: 'the scheduled reminder has to be registered with the OS',
    );

    // Stay alive while CI opens the shade and photographs it: tearing the app
    // down clears its notifications, so the picture has to happen now.
    await Future<void>.delayed(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 1));
  });
}
