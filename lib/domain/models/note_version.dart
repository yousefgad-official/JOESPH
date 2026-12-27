/// One earlier state of a note.
class NoteVersion {
  const NoteVersion({
    required this.id,
    required this.noteId,
    required this.title,
    required this.body,
    this.bodyDelta,
    required this.savedAt,
  });

  final String id;
  final String noteId;
  final String title;
  final String body;
  final String? bodyDelta;
  final DateTime savedAt;

  String get preview {
    final flat = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= 70) return flat;
    return '${flat.substring(0, 70)}…';
  }
}
