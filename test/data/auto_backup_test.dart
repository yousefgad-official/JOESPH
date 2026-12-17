import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/backup/auto_backup.dart';

void main() {
  test('a schedule that was never run is due', () {
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 17),
        last: null,
        everyDays: 3,
      ),
      isTrue,
    );
  });

  test('nothing is due before the interval passes', () {
    final last = DateTime(2026, 12, 17, 9);
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 19, 23),
        last: last,
        everyDays: 3,
      ),
      isFalse,
    );
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 20, 9),
        last: last,
        everyDays: 3,
      ),
      isTrue,
    );
  });

  test('a clock that moved backwards still writes a backup', () {
    expect(
      AutoBackup.isDue(
        now: DateTime(2026, 12, 1),
        last: DateTime(2026, 12, 17),
        everyDays: 7,
      ),
      isTrue,
    );
  });

  test('an interval of zero means off, not every launch', () {
    expect(
      AutoBackup.isDue(now: DateTime(2026, 12, 17), last: null, everyDays: 0),
      isFalse,
    );
  });

  test('only the newest five automatic backups are kept', () async {
    final directory = await Directory.systemTemp.createTemp('joesph_auto');
    addTearDown(() => directory.delete(recursive: true));
    for (var index = 1; index <= 8; index++) {
      final name = 'auto-2026-12-${index.toString().padLeft(2, '0')}'
          'T10-00-00.joesph';
      await File('${directory.path}/$name').writeAsString('x');
    }
    await File('${directory.path}/keep-me.txt').writeAsString('not a backup');

    await AutoBackup.prune(directory);

    final left = await directory
        .list()
        .where((entity) => entity.path.endsWith('.joesph'))
        .length;
    expect(left, AutoBackup.keepFiles);
    expect(
      await File('${directory.path}/auto-2026-12-08T10-00-00.joesph').exists(),
      isTrue,
    );
    expect(
      await File('${directory.path}/auto-2026-12-01T10-00-00.joesph').exists(),
      isFalse,
    );
    expect(await File('${directory.path}/keep-me.txt').exists(), isTrue);
  });
}
