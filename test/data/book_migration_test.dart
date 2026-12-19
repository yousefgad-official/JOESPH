import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/domain/models/document_item.dart';

/// The upgrade that added the reading library must not touch what is already
/// on the device: a user opening the new build finds every document, task and
/// transaction exactly where it was.
void main() {
  test('a database from v12 gains the books table and keeps its data', () async {
    final directory = Directory.systemTemp.createTempSync('joesph-migration');
    final file = File('${directory.path}/joesph.sqlite');
    addTearDown(() {
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    });

    // A database at the current schema, with one document in it.
    final first = AppDatabase(NativeDatabase(file));
    await first
        .into(first.documents)
        .insert(
          DocumentsCompanion.insert(
            id: 'doc-1',
            path: '/device/report.pdf',
            title: 'تقرير',
            kind: DocumentKind.pdf,
            addedAt: DateTime(2026, 12, 19),
          ),
        );
    // Put the file back in the shape a v12 device has: no books table.
    await first.customStatement('DROP TABLE books');
    await first.customStatement('PRAGMA user_version = 12');
    await first.close();

    // Opening it again runs the upgrade from 12 to 13.
    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);

    final documents = await second.select(second.documents).get();
    expect(documents, hasLength(1));
    expect(documents.single.title, 'تقرير');

    // The new table exists and takes a row.
    await second
        .into(second.books)
        .insert(
          BooksCompanion.insert(
            id: 'book-1',
            path: '/device/books/tawheed.pdf',
            title: 'كتاب التوحيد',
            addedAt: DateTime(2026, 12, 19),
          ),
        );
    final books = await second.select(second.books).get();
    expect(books, hasLength(1));
    expect(books.single.title, 'كتاب التوحيد');
  });
}
