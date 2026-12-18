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
}
