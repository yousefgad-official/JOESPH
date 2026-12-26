import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/documents/reading_positions.dart';

void main() {
  late Directory folder;
  late ReadingPositions positions;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('joesph-reading');
    positions = ReadingPositions(File('${folder.path}/reading.json'));
  });

  tearDown(() async {
    if (await folder.exists()) await folder.delete(recursive: true);
  });

  test('a file nobody has read starts on page one', () async {
    expect(await positions.pageOf('/docs/a.pdf'), 1);
    expect(await positions.bookmarksOf('/docs/a.pdf'), isEmpty);
  });

  test('the page the user stopped at comes back next time', () async {
    await positions.setPage('/docs/a.pdf', 7);
    expect(await positions.pageOf('/docs/a.pdf'), 7);
    // A different file keeps its own place.
    expect(await positions.pageOf('/docs/b.pdf'), 1);
  });

  test('a bookmark goes on and off, and the page stays put', () async {
    await positions.setPage('/docs/a.pdf', 3);
    expect(await positions.toggleBookmark('/docs/a.pdf', 3), isTrue);
    expect(await positions.bookmarksOf('/docs/a.pdf'), [3]);
    expect(await positions.pageOf('/docs/a.pdf'), 3);

    expect(await positions.toggleBookmark('/docs/a.pdf', 3), isFalse);
    expect(await positions.bookmarksOf('/docs/a.pdf'), isEmpty);
    expect(await positions.pageOf('/docs/a.pdf'), 3);
  });

  test('a corrupt file is not a crash', () async {
    await File('${folder.path}/reading.json').writeAsString('{not json');
    expect(await positions.pageOf('/docs/a.pdf'), 1);
    await positions.setPage('/docs/a.pdf', 2);
    expect(await positions.pageOf('/docs/a.pdf'), 2);
  });
}
