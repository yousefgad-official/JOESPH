import 'dart:async';

import '../../domain/models/book.dart';
import '../../domain/repositories/book_repository.dart';

/// The library before a catalog link exists.
///
/// It holds no books and says so, rather than shipping sample titles the user
/// never chose. Once the catalog source is set, this is the class that gets a
/// real implementation behind the same interface.
class MemoryBookRepository implements BookRepository {
  final _controller = StreamController<List<Book>>.broadcast();
  static const List<Book> _books = [];

  @override
  Stream<List<Book>> watch() async* {
    yield _books;
    yield* _controller.stream;
  }

  @override
  Future<bool> startDownload(String bookId) async => false;

  @override
  Future<void> pauseDownload(String bookId) async {}

  @override
  Future<void> removeDownload(String bookId) async {}

  @override
  Future<void> saveProgress(String bookId, int page) async {}
}
