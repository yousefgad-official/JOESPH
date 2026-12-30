import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/notifications/notification_service.dart';

/// Android groups notifications by channel and the user silences them one
/// channel at a time. One shared channel meant muting medicine reminders also
/// muted prayer times, which is why every kind carries its own.
void main() {
  test('every kind of alert has its own channel', () {
    final ids = NotificationKind.values
        .map((kind) => kind.channelId)
        .toList();
    final names = NotificationKind.values
        .map((kind) => kind.channelName)
        .toList();

    expect(ids.toSet(), hasLength(ids.length), reason: 'channel ids collide');
    expect(
      names.toSet(),
      hasLength(names.length),
      reason: 'two kinds would show the same name in Android settings',
    );
    for (final kind in NotificationKind.values) {
      expect(kind.channelId.trim(), isNotEmpty);
      expect(kind.channelName.trim(), isNotEmpty);
      expect(kind.channelDescription.trim(), isNotEmpty);
    }
  });

  test('an alert is posted on the channel of its own kind', () {
    for (final kind in NotificationKind.values) {
      expect(kind.androidDetails.channelId, kind.channelId);
      expect(kind.androidDetails.channelName, kind.channelName);
    }
  });

  test('the seven kinds the app needs are all there', () {
    expect(NotificationKind.values, hasLength(7));
    expect(
      NotificationKind.values,
      containsAll(<NotificationKind>[
        NotificationKind.medication,
        NotificationKind.prayer,
        NotificationKind.adhkar,
        NotificationKind.habit,
        NotificationKind.event,
        NotificationKind.finance,
        NotificationKind.quickAdd,
      ]),
    );
  });
}
