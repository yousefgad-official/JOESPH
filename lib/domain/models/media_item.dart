/// What kind of local media a row points at.
enum MediaKind { audio, video }

/// One file in the library. Only the path is stored: the file stays where the
/// user keeps it.
class MediaItem {
  const MediaItem({
    required this.id,
    required this.path,
    required this.title,
    required this.kind,
    this.durationMs = 0,
    this.positionMs = 0,
    this.speedPermille = 1000,
    this.favourite = false,
    this.playedCount = 0,
    required this.addedAt,
    this.lastPlayedAt,
  });

  final String id;
  final String path;
  final String title;
  final MediaKind kind;
  final int durationMs;
  final int positionMs;
  final int speedPermille;
  final bool favourite;
  final int playedCount;
  final DateTime addedAt;
  final DateTime? lastPlayedAt;

  double get progress =>
      durationMs <= 0 ? 0 : (positionMs / durationMs).clamp(0, 1);

  double get speed => speedPermille / 1000;

  bool get isFinished => durationMs > 0 && positionMs >= durationMs - 2000;
}
