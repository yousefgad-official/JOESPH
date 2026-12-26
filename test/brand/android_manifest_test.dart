import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The release build reads the main manifest only. A permission that lives in
/// the debug manifest is a permission the shipped app does not have.
void main() {
  test('the release manifest asks for the internet permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(
      manifest,
      contains('android.permission.INTERNET'),
      reason:
          'the assistant reaches its provider over the network, and a release '
          'build without this permission fails every request',
    );
  });

  test('a reboot does not lose the reminders', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(
      manifest,
      contains('android.permission.RECEIVE_BOOT_COMPLETED'),
      reason:
          'without it the system cannot hand the alarms back after a reboot',
    );
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
      ),
      reason:
          'the plugin re-registers what it was holding when the phone boots',
    );
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
      ),
      reason: 'without this receiver a scheduled alert never fires at all',
    );
  });

  // "Use my location" on the prayer screen reads the position once, at the
  // moment of the press. A background location permission would let the app
  // follow the user between presses, which this app never does.
  test('location is a while-in-use permission only', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(
      manifest,
      contains('android.permission.ACCESS_COARSE_LOCATION'),
      reason: 'the prayer screen needs the device position to calculate',
    );
    expect(
      manifest,
      contains('android.permission.ACCESS_FINE_LOCATION'),
      reason: 'a coarse fix alone can put the city wrong',
    );
    expect(
      RegExp(r'<uses-permission[^>]*ACCESS_BACKGROUND_LOCATION')
          .hasMatch(manifest),
      isFalse,
      reason:
          'the app reads the position once when the user asks, and never '
          'follows them afterwards',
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
