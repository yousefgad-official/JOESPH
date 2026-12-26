/// The kinds of document the library knows how to open.
enum DocumentKind { pdf, word, text, image, other }

/// One document in the library.
class DocumentItem {
  const DocumentItem({
    required this.id,
    required this.path,
    required this.title,
    required this.kind,
    this.sizeBytes = 0,
    this.favourite = false,
    required this.addedAt,
    this.openedAt,
  });

  final String id;
  final String path;
  final String title;
  final DocumentKind kind;
  final int sizeBytes;
  final bool favourite;
  final DateTime addedAt;
  final DateTime? openedAt;

  static DocumentKind kindFromPath(String path) {
    final extension = path.split('.').last.toLowerCase();
    return switch (extension) {
      'pdf' => DocumentKind.pdf,
      'doc' || 'docx' || 'rtf' || 'odt' => DocumentKind.word,
      'txt' || 'md' || 'csv' => DocumentKind.text,
      'png' || 'jpg' || 'jpeg' || 'webp' || 'heic' => DocumentKind.image,
      _ => DocumentKind.other,
    };
  }
}
