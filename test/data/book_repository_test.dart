import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_book_repository.dart';
import 'package:joesph/domain/models/book.dart';

/// The reading library reports a book whose file is gone as missing instead of
/// failing when it is opened. The check that decides that runs for every row on
/// every emission of the table, so it belongs off the UI isolate.
///
/// The check is real file I/O now, so the stream emits when the disk answers and
/// not after a fixed number of event-loop turns. `pumpEventQueue` was enough
/// while the check was synchronous and stopped being enough the moment it was
/// awaited: the test then read an empty list and failed with `Bad state: No
/// element` about one run in ten. Every wait below is on the thing itself.
void main() {
  late AppDatabase db;
  late DriftBookRepository books;
  late Directory folder;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    books = DriftBookRepository(db);
    folder = await Directory.systemTemp.createTemp('joesph-books');
  });

  tearDown(() async {
    await db.close();
    if (await folder.exists()) await folder.delete(recursive: true);
  });

  /// Waits until [condition] holds, or fails the test saying what never came.
  Future<void> waitFor(
    bool Function() condition,
    String what, {
    Duration limit = const Duration(seconds: 10),
  }) async {
    final deadline = DateTime.now().add(limit);
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('$what did not happen within ${limit.inSeconds}s');
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test('a book whose file is there is readable, one whose file is gone is not', () async {
    final present = File('${folder.path}/lease.pdf')
      ..writeAsBytesSync([1, 2, 3]);
    final gone = '${folder.path}/deleted.pdf';

    await books.addFromDevice(
      path: present.path,
      title: 'عقد الإيجار',
      sizeBytes: 3,
    );
    await books.addFromDevice(path: gone, title: 'كتاب اتمسح', sizeBytes: 9);

    final rows = await books.watch().first;
    final byTitle = {for (final book in rows) book.title: book};

    expect(
      byTitle['عقد الإيجار']!.filePath,
      present.path,
      reason: 'the file is there, so the book is readable',
    );
    expect(
      byTitle['كتاب اتمسح']!.filePath,
      isNull,
      reason: 'the row stays and says the file is missing; it does not vanish',
    );
  });

  test('deleting the file after the list is open reports it as missing', () async {
    final file = File('${folder.path}/notes.pdf')..writeAsBytesSync([1]);
    await books.addFromDevice(path: file.path, title: 'ملاحظات', sizeBytes: 1);

    final emissions = <List<Book>>[];
    final subscription = books.watch().listen(emissions.add);
    addTearDown(subscription.cancel);

    await waitFor(() => emissions.isNotEmpty, 'the first read of the library');
    expect(emissions.last.single.filePath, file.path);

    final id = emissions.last.single.id;
    file.deleteSync();
    // Any write to the table makes it emit again, which re-checks the file.
    await books.saveProgress(id, 2);

    await waitFor(
      () => emissions.length >= 2,
      'a second read of the library after the file was deleted',
    );
    expect(
      emissions.last.single.filePath,
      isNull,
      reason: 'the second emission is checked again, not served from the first',
    );
  });
}
