import 'dart:io';

import 'package:drift/drift.dart';

import '../../domain/models/book.dart';
import '../../domain/repositories/book_repository.dart';
import '../db/app_database.dart';

/// The reading library on the device.
///
/// The row is what the app knows about a file the user picked; the file itself
/// stays where the user put it. Whether the file is still there is checked when
/// the library is read, so a book whose file was deleted shows as missing
/// instead of failing at the moment it is opened.
class DriftBookRepository implements BookRepository {
  DriftBookRepository(this._db);

  final AppDatabase _db;

  /// Asynchronous on purpose: the check runs for every row every time the
  /// table emits, and existsSync on the UI isolate blocked the frame that was
  /// drawing the list.
  Future<Book> _toBook(BookRow row) async {
    final exists = await File(row.path).exists();
    return Book(
      id: row.id,
      title: row.title,
      author: row.author,
      pages: row.pages,
      sizeBytes: row.sizeBytes,
      filePath: exists ? row.path : null,
      lastPage: row.lastPage,
      hasText: row.hasText,
      coverPath: row.coverPath,
    );
  }

  @override
  Stream<List<Book>> watch() => (_db.select(_db.books)
        ..orderBy([(t) => OrderingTerm.desc(t.addedAt)]))
      .watch()
      .asyncMap((rows) async => [for (final row in rows) await _toBook(row)]);

  @override
  Future<Book> addFromDevice({
    required String path,
    required String title,
    required int sizeBytes,
    int pages = 0,
    bool hasText = false,
    String? coverPath,
  }) async {
    final book = Book(
      id: 'book-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      sizeBytes: sizeBytes,
      filePath: path,
      pages: pages,
      hasText: hasText,
      coverPath: coverPath,
    );
    await _db
        .into(_db.books)
        .insert(
          BooksCompanion.insert(
            id: book.id,
            path: path,
            title: title,
            sizeBytes: Value(sizeBytes),
            pages: Value(pages),
            hasText: Value(hasText),
            coverPath: Value(coverPath),
            addedAt: DateTime.now(),
          ),
        );
    return book;
  }

  @override
  Future<void> remove(String bookId) async {
    final row = await (_db.select(
      _db.books,
    )..where((t) => t.id.equals(bookId))).getSingleOrNull();
    await (_db.delete(_db.books)..where((t) => t.id.equals(bookId))).go();
    // The file and the cover were made for this row. Removing the row without
    // them would leave a PDF and a PNG behind for every book ever removed.
    final stored = row?.path;
    if (stored != null && stored.contains('/books/')) {
      final file = File(stored);
      if (file.existsSync()) {
        try {
          await file.delete();
        } catch (_) {
          // A file that cannot be deleted is not worth failing the removal.
        }
      }
    }
    final cover = row?.coverPath;
    if (cover != null) {
      final file = File(cover);
      if (file.existsSync()) {
        try {
          await file.delete();
        } catch (_) {
          // A cover that cannot be deleted is not worth failing the removal.
        }
      }
    }
  }

  @override
  Future<void> saveProgress(String bookId, int page) async {
    await (_db.update(_db.books)..where((t) => t.id.equals(bookId))).write(
      BooksCompanion(lastPage: Value(page)),
    );
  }
}
