/// A file the user hung on a note. The bytes live in the app's own folder; the
/// row keeps the path so the note can show it again after a restart.
class NoteAttachment {
  const NoteAttachment({
    required this.id,
    required this.noteId,
    required this.path,
    this.name = '',
    required this.addedAt,
  });

  final String id;
  final String noteId;
  final String path;
  final String name;
  final DateTime addedAt;

  /// Whether the file is one an image widget can draw. Anything else gets an
  /// icon: the app can carry a file it cannot show.
  bool get isImage {
    final lower = path.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.heic');
  }
}
