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
}
