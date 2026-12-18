import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The release build reads the main manifest only. A permission that lives in
/// the debug manifest is a permission the shipped app does not have.
void main() {
  test('the release manifest asks for the internet permission', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(
      manifest,
      contains('android.permission.INTERNET'),
      reason:
          'the assistant reaches its provider over the network, and a release '
          'build without this permission fails every request',
    );
  });

  test('a reboot does not lose the reminders', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(
      manifest,
      contains('android.permission.RECEIVE_BOOT_COMPLETED'),
      reason: 'without it the system cannot hand the alarms back after a reboot',
    );
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
      ),
      reason: 'the plugin re-registers what it was holding when the phone boots',
    );
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
      ),
      reason: 'without this receiver a scheduled alert never fires at all',
    );
  });

  // The released 0.2.0 APK shipped without res/drawable/ic_notification: the
  // resource shrinker saw no reference to it, because the name only exists in
  // Dart. flutter_local_notifications threw invalid_icon from startup, before
  // the first frame, and the app opened on a black screen. The keep file is the
  // fix, so its absence has to fail here rather than on the user's phone.
  test('the notification icon survives the release resource shrinker', () {
    final icon = File('android/app/src/main/res/drawable/ic_notification.xml');
    expect(
      icon.existsSync(),
      isTrue,
      reason: 'the notification icon is what the alert shade draws',
    );

    final keep = File('android/app/src/main/res/raw/keep.xml');
    expect(
      keep.existsSync(),
      isTrue,
      reason:
          'without a keep file the release build deletes the icon, and the app '
          'never draws its first frame',
    );
    expect(
      keep.readAsStringSync(),
      contains('@drawable/ic_notification'),
      reason: 'the keep file has to name the icon the app looks up at runtime',
    );
  });
}
