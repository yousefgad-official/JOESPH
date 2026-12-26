import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves the screenshots the integration test takes into ./screenshots so the
/// CI run can hand back pictures of the app actually working on the emulator.
Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final directory = Directory('screenshots')..createSync(recursive: true);
    File('${directory.path}${Platform.pathSeparator}$name.png')
        .writeAsBytesSync(bytes);
    return true;
  },
);
