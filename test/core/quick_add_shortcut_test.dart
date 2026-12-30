import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/notifications/quick_add_shortcut.dart';

/// The shortcut in the notification shade asks for a blank note, and nothing
/// else does. Every other alert the app posts carries its own payload, so a
/// medicine reminder that is tapped must never open the note editor.
void main() {
  setUp(QuickAddShortcut.reset);

  NotificationResponse response({String? actionId, String? payload}) =>
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        id: QuickAddShortcut.notificationId,
        actionId: actionId,
        payload: payload,
      );

  test('the action button asks for a new note', () {
    QuickAddShortcut.handle(
      response(
        actionId: QuickAddShortcut.actionId,
        payload: QuickAddShortcut.payload,
      ),
    );

    expect(QuickAddShortcut.requests.value, 1);
  });

  test('a tap on the shortcut body asks for the same note', () {
    // A tap on the body arrives with no action id at all: the platform only
    // puts one in the extras when a button was pressed.
    QuickAddShortcut.handle(response(payload: QuickAddShortcut.payload));

    expect(QuickAddShortcut.requests.value, 1);
  });

  test('another alert that is tapped leaves the count alone', () {
    QuickAddShortcut.handle(response(payload: 'joesph.medication.42'));

    expect(QuickAddShortcut.requests.value, 0);
  });

  test('two presses are two requests', () {
    QuickAddShortcut.handle(response(actionId: QuickAddShortcut.actionId));
    QuickAddShortcut.handle(response(actionId: QuickAddShortcut.actionId));

    expect(QuickAddShortcut.requests.value, 2);
  });
}
