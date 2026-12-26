import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/storage_migration.dart';

/// The one-time move out of the picker's cache: a file that is still there is
/// copied into the app and the row follows it; a file that is gone is left
/// alone and keeps saying it is missing.
void main() {
  test('a cached file that still exists is moved in, a missing one is not', () async {
    final root = Directory.systemTemp.createTempSync('joesph-storage');
    addTearDown(() => root.deleteSync(recursive: true));
    final support = Directory('${root.path}/support')..createSync();
    final cache = Directory('${root.path}/cache')..createSync();

    final alive = File('${cache.path}/alive.pdf')..writeAsBytesSync([1, 2, 3]);
    final gone = File('${cache.path}/gone.pdf');

    final db = AppDatabase(NativeDatabase(File('${root.path}/db.sqlite')));
    addTearDown(db.close);
    await db.into(db.books).insert(
      BooksCompanion.insert(
        id: 'b-alive',
        path: alive.path,
        title: 'كتاب موجود',
        addedAt: DateTime(2026, 12, 19),
      ),
    );
    await db.into(db.books).insert(
      BooksCompanion.insert(
        id: 'b-gone',
        path: gone.path,
        title: 'كتاب ضايع',
        addedAt: DateTime(2026, 12, 19),
      ),
    );

    await StorageMigration(db).runOnce(supportDirectory: support);

    final rows = await db.select(db.books).get();
    final moved = rows.firstWhere((row) => row.id == 'b-alive');
    final missing = rows.firstWhere((row) => row.id == 'b-gone');

    expect(moved.path, contains('${support.path}/books/'));
    expect(File(moved.path).existsSync(), isTrue);
    expect(File(moved.path).readAsBytesSync(), [1, 2, 3]);
    expect(moved.sizeBytes, 3);

    // The missing file keeps its path: nothing is invented.
    expect(missing.path, gone.path);

    // Running again changes nothing.
    await StorageMigration(db).runOnce(supportDirectory: support);
    final again = await db.select(db.books).get();
    expect(again.firstWhere((row) => row.id == 'b-alive').path, moved.path);
  });
}
