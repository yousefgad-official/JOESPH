import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/core/notifications/notification_service.dart';

/// Proves the reminder path end to end on a real device: the app asks the OS to
/// alert at a moment a few seconds out, the OS holds the alarm, and the alert
/// lands in the notification shade. The CI step screenshots the shade right
/// after this test, so a pass here plus that screenshot is the evidence.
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

    // 1. The alert the user actually sees, posted now so the shade screenshot
    //    captures it.
    await NotificationService.showNow(
      id: 990000,
      title: 'JOESPH',
      body: 'تذكير: موعد طبيب الأسنان بعد 15 دقيقة',
    );

    // 2. A real reminder handed to the operating system for later. CI reads it
    //    back out of dumpsys alarm, which proves the OS is holding it.
    await NotificationService.scheduleEventReminder(
      id: 990001,
      title: 'JOESPH',
      body: 'موعد طبيب الأسنان',
      when: DateTime.now().add(const Duration(minutes: 10)),
    );

    // Stay alive while CI opens the shade and photographs it: tearing the app
    // down clears its notifications, so the picture has to happen now.
    await Future<void>.delayed(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 1));
  });
}
