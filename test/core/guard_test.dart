import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/errors/guard.dart';

void main() {
  test('a call that succeeds reports nothing', () async {
    var failures = 0;
    final ok = await guard(() async {}, onFailure: () => failures++);
    expect(ok, isTrue);
    expect(failures, 0);
  });

  test('a call that throws is caught and reported', () async {
    var failures = 0;
    final ok = await guard(
      () async => throw StateError('the player is not there'),
      onFailure: () => failures++,
    );
    expect(ok, isFalse);
    expect(failures, 1);
  });
}
