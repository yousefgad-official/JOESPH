import '../models/book.dart';

/// The reading library.
///
/// Books arrive from the user's device: the app bundles none and hosts none.
/// The library therefore only knows what the user added, and a book whose file
/// has gone missing says so instead of pretending to open.
abstract class BookRepository {
  Stream<List<Book>> watch();

  /// Adds a PDF the user picked from their device. The size comes from the
  /// file itself; the title falls back to the file name.
  Future<Book> addFromDevice({
    required String path,
    required String title,
    required int sizeBytes,
    int pages,
    bool hasText,
    String? coverPath,
  });

  /// Removes a book from the library. The file on the device is the user's and
  /// is not deleted by the app.
  Future<void> remove(String bookId);

  /// Remembers where the reader was left off.
  Future<void> saveProgress(String bookId, int page);
}
