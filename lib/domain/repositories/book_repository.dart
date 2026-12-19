import '../models/book.dart';

/// The reading library.
///
/// Nothing is bundled with the app and nothing is invented: the catalog comes
/// from the library link the user provides, and a book only leaves this
/// repository as a row once it is in the catalog. With no link set, the
/// library is empty and the screen says so.
abstract class BookRepository {
  Stream<List<Book>> watch();

  /// Starts or resumes a download. Returns false when there is nothing to
  /// download from yet, so the screen can say why instead of spinning.
  Future<bool> startDownload(String bookId);

  Future<void> pauseDownload(String bookId);

  /// Removes the downloaded file and keeps the book in the catalog.
  Future<void> removeDownload(String bookId);

  /// Remembers where the reader was left off.
  Future<void> saveProgress(String bookId, int page);
}
