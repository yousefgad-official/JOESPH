/// A note, its folder and its tags. Body is plain text with light Markdown.
class Folder {
  const Folder({
    required this.id,
    required this.name,
    this.parentId,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? parentId;
  final DateTime createdAt;
}

class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    this.bodyDelta,
    this.colorHex,
    this.reminderAt,
    this.coverPath,
    this.lockHash,
    this.lockSalt,
    this.folderId,
    this.tags = const <String>[],
    this.pinned = false,
    this.favorite = false,
    this.archived = false,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;

  /// The same note as a rich-text delta, when it has been written in the
  /// editor that way. Absent on notes written before the editor was rich.
  final String? bodyDelta;

  /// The note's own colour, as `#RRGGBB`, or null for the page's own.
  final String? colorHex;

  /// When the user asked to be reminded of this note, if they did.
  final DateTime? reminderAt;

  /// The picture the user chose as this note's cover, if they chose one.
  final String? coverPath;

  /// The salted hash of the note's PIN, when the note is locked.
  final String? lockHash;
  final String? lockSalt;

  bool get isLocked => lockHash != null && lockSalt != null;
  final String? folderId;
  final List<String> tags;
  final bool pinned;
  final bool favorite;
  final bool archived;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isTrashed => deletedAt != null;

  /// One line of body text for list rows.
  String get preview {
    final flat = body
        .replaceAll(RegExp(r'[#*_>`~-]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (flat.length <= 90) return flat;
    return '${flat.substring(0, 90)}…';
  }

  Note copyWith({
    String? title,
    String? body,
    String? bodyDelta,
    String? colorHex,
    bool clearColor = false,
    DateTime? reminderAt,
    bool clearReminder = false,
    String? coverPath,
    bool clearCover = false,
    String? lockHash,
    String? lockSalt,
    bool clearLock = false,
    String? folderId,
    bool clearFolder = false,
    List<String>? tags,
    bool? pinned,
    bool? favorite,
    bool? archived,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      bodyDelta: bodyDelta ?? this.bodyDelta,
      colorHex: clearColor ? null : (colorHex ?? this.colorHex),
      reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
      coverPath: clearCover ? null : (coverPath ?? this.coverPath),
      lockHash: clearLock ? null : (lockHash ?? this.lockHash),
      lockSalt: clearLock ? null : (lockSalt ?? this.lockSalt),
      folderId: clearFolder ? null : (folderId ?? this.folderId),
      tags: tags ?? this.tags,
      pinned: pinned ?? this.pinned,
      favorite: favorite ?? this.favorite,
      archived: archived ?? this.archived,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
