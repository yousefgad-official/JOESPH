import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The player has to hear the end of the file: without it the screen kept a
/// pause button over a finished clip and saved a position at the very end.
///
/// A real decoder is not available in a unit test, so this guards the wiring
/// itself, and the device run's video screenshot is the visual proof.
void main() {
  test('the player listens for the end of the file', () {
    final source = File(
      'lib/features/media/video_player_page.dart',
    ).readAsStringSync();

    expect(source, contains('stream.completed.listen'));
    expect(source, contains('_player.seek(Duration.zero)'));
  });
}
