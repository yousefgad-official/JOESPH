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

    final when = DateTime.now().add(const Duration(seconds: 8));
    await NotificationService.scheduleEventReminder(
      id: 990001,
      title: 'JOESPH',
      body: 'تذكير: موعد طبيب الأسنان',
      when: when,
    );

    // Wait past the trigger so the alarm fires while the app is still running.
    await Future<void>.delayed(const Duration(seconds: 16));
    await tester.pump(const Duration(seconds: 1));
  });
}
