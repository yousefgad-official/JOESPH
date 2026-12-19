/// One book in the reading library.
///
/// The books are not bundled with the app: the user downloads them, so every
/// book carries its own download state. A book that is not downloaded still
/// shows its title, author, pages and size, because that is what the user
/// decides on before spending the download.
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.pages,
    required this.sizeBytes,
    this.downloaded = false,
    this.downloadProgress,
    this.lastPage = 0,
    this.hasText = false,
  });

  final String id;
  final String title;
  final String author;
  final int pages;
  final int sizeBytes;

  /// True once the file is on the device and the book opens straight away.
  final bool downloaded;

  /// 0 to 1 while a download is running, null when none is.
  final double? downloadProgress;

  /// The page the reader opens on: where the book was left off.
  final int lastPage;

  /// Scanned books have no text layer, so search and an outline cannot be
  /// offered for them. The flag comes from the file, not from a guess.
  final bool hasText;

  bool get downloading => downloadProgress != null;

  double get readFraction => pages == 0 ? 0 : lastPage / pages;

  /// The letter on the placeholder cover. No cover image exists before the
  /// book is downloaded, and an invented one would be a lie.
  String get coverLetter => title.trim().isEmpty ? '?' : title.trim()[0];

  Book copyWith({
    bool? downloaded,
    double? downloadProgress,
    bool clearDownloadProgress = false,
    int? lastPage,
  }) => Book(
    id: id,
    title: title,
    author: author,
    pages: pages,
    sizeBytes: sizeBytes,
    downloaded: downloaded ?? this.downloaded,
    downloadProgress: clearDownloadProgress
        ? null
        : (downloadProgress ?? this.downloadProgress),
    lastPage: lastPage ?? this.lastPage,
    hasText: hasText,
  );
}
