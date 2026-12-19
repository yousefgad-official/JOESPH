import 'dart:async';

import '../../domain/models/book.dart';
import '../../domain/repositories/book_repository.dart';

/// The library before a catalog link exists.
///
/// With no books passed in it holds none and says so, rather than shipping
/// sample titles the user never chose. The reading position is kept here so a
/// book reopens where it was left, and the library row can show how far it got.
class MemoryBookRepository implements BookRepository {
  MemoryBookRepository({List<Book> books = const []}) : _books = [...books];

  final List<Book> _books;
  final _controller = StreamController<List<Book>>.broadcast();

  @override
  Stream<List<Book>> watch() async* {
    yield List<Book>.unmodifiable(_books);
    yield* _controller.stream;
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List<Book>.unmodifiable(_books));
    }
  }

  int _indexOf(String bookId) => _books.indexWhere((book) => book.id == bookId);

  @override
  Future<bool> startDownload(String bookId) async {
    // No catalog link is set yet, so there is nothing to download from. The
    // screen turns false into a sentence instead of a spinner that never ends.
    return false;
  }

  @override
  Future<void> pauseDownload(String bookId) async {}

  @override
  Future<void> removeDownload(String bookId) async {
    final index = _indexOf(bookId);
    if (index < 0) return;
    _books[index] = _books[index].copyWith(
      downloaded: false,
      clearDownloadProgress: true,
    );
    _emit();
  }

  @override
  Future<void> saveProgress(String bookId, int page) async {
    final index = _indexOf(bookId);
    if (index < 0) return;
    _books[index] = _books[index].copyWith(lastPage: page);
    _emit();
  }
}
