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

  test('a synchronous throw is caught too', () async {
    var failures = 0;
    final ok = await guard(
      () => throw ArgumentError('no plugin'),
      onFailure: () => failures++,
    );
    expect(ok, isFalse);
    expect(failures, 1);
  });

  test('a value that comes back is handed to the caller', () async {
    var failures = 0;
    final picked = await guardValue(
      () async => <String>['srt'],
      onFailure: () => failures++,
    );
    expect(picked, ['srt']);
    expect(failures, 0);
  });

  test('a value that throws becomes nothing, and the failure is reported', () async {
    var failures = 0;
    final picked = await guardValue<String>(
      () async => throw StateError('the picker is not there'),
      onFailure: () => failures++,
    );
    expect(picked, isNull);
    expect(failures, 1);
  });
}
