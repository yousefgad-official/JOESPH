/// One book in the reading library.
///
/// Books are added from the user's own device, never bundled with the app and
/// never fetched from a link. Everything shown about a book — its size, its
/// pages, whether it still exists — comes from the file itself.
class Book {
  const Book({
    required this.id,
    required this.title,
    this.author = '',
    this.pages = 0,
    required this.sizeBytes,
    this.filePath,
    this.lastPage = 0,
    this.hasText = false,
    this.coverPath,
  });

  final String id;
  final String title;

  /// Empty when the file carries no author. A wrong author in a religious app
  /// is worse than a missing one, so it is left out rather than guessed.
  final String author;

  /// Zero when the file's page count is not known yet.
  final int pages;

  final int sizeBytes;

  /// Where the file is on the device. Null when it was removed or moved, which
  /// is the one case where a book cannot be read.
  final String? filePath;

  /// The page the reader opens on: where the book was left off.
  final int lastPage;

  /// A thumbnail of the first page, made when the book is added. Null when the
  /// file could not be rendered, in which case the row shows a letter instead.
  final String? coverPath;

  /// Scanned books have no text layer, so search and an outline cannot be
  /// offered for them. The flag comes from the file, not from a guess.
  final bool hasText;

  /// A book whose file is not on the device any more.
  bool get fileMissing => filePath == null;

  double get readFraction =>
      pages <= 0 ? 0 : (lastPage / pages).clamp(0.0, 1.0);

  /// The letter on the placeholder cover. No cover image exists before the
  /// book is opened, and an invented one would be a lie.
  String get coverLetter => title.trim().isEmpty ? '?' : title.trim()[0];

  Book copyWith({
    int? pages,
    String? filePath,
    int? lastPage,
    String? author,
    String? coverPath,
  }) =>
      Book(
        id: id,
        title: title,
        author: author ?? this.author,
        pages: pages ?? this.pages,
        sizeBytes: sizeBytes,
        filePath: filePath ?? this.filePath,
        lastPage: lastPage ?? this.lastPage,
        hasText: hasText,
        coverPath: coverPath ?? this.coverPath,
      );
}
