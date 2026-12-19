import 'dart:async';

import '../../domain/models/book.dart';
import '../../domain/repositories/book_repository.dart';

/// The library in memory, for a session.
///
/// The real library reads and writes the same shape through the database; this
/// one keeps the interface honest while the storage layer is wired, and holds
/// whatever books are passed in (a capture, a test) without shipping any of
/// its own.
class MemoryBookRepository implements BookRepository {
  MemoryBookRepository({List<Book> books = const []}) : _books = [...books];

  final List<Book> _books;
  final _controller = StreamController<List<Book>>.broadcast();
  var _next = 0;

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
  Future<Book> addFromDevice({
    required String path,
    required String title,
    required int sizeBytes,
    int pages = 0,
    bool hasText = false,
    String? coverPath,
  }) async {
    final book = Book(
      id: 'book-${DateTime.now().microsecondsSinceEpoch}-${_next++}',
      title: title,
      sizeBytes: sizeBytes,
      filePath: path,
      pages: pages,
      hasText: hasText,
      coverPath: coverPath,
    );
    _books.insert(0, book);
    _emit();
    return book;
  }

  @override
  Future<void> remove(String bookId) async {
    _books.removeWhere((book) => book.id == bookId);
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
