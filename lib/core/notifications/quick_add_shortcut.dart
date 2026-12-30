import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The quick-add shortcut in the notification shade.
///
/// The owner asked for a note to start from three places: the home screen, the
/// navigation bar, and the notification. The first two are buttons on a screen.
/// This is the third, and the only one that works while another app is open.
///
/// The operating system owns the notification; the app only puts it there. A
/// press brings this app to the front and the platform hands the response back
/// here, where it is counted. The shell listens to the count and opens a blank
/// note. A count rather than a flag, so a second press is never lost, and never
/// applied twice.
class QuickAddShortcut {
  QuickAddShortcut._();

  /// The action button's id. The platform hands it back with the response.
  static const actionId = 'joesph.quick-note';

  /// The payload carried by the notification, so a tap on its body opens the
  /// same editor the action button does.
  static const payload = 'joesph.quick-note';

  /// One id for the shortcut, so turning it on again replaces the shade entry
  /// instead of stacking a second one.
  static const notificationId = 910701;

  /// How many presses have not been answered yet.
  static final ValueNotifier<int> requests = ValueNotifier<int>(0);

  /// Handles the platform's response to the shortcut. Anything that is not this
  /// shortcut - a medicine reminder, a prayer alert - leaves the count alone.
  static void handle(NotificationResponse response) {
    if (response.actionId == actionId || response.payload == payload) {
      requests.value++;
    }
  }

  /// Forgets every unanswered press. Used by the tests between cases.
  @visibleForTesting
  static void reset() => requests.value = 0;
}
