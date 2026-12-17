import '../models/media_item.dart';

/// The local media library. Files are never copied or uploaded; the app keeps
/// the path plus where the user got to.
abstract class MediaRepository {
  Stream<List<MediaItem>> watch({bool favouritesOnly = false});

  /// Adds a file if it is not already in the library. Returns the item.
  Future<MediaItem> add({
    required String path,
    required String title,
    required MediaKind kind,
    int durationMs,
  });

  Future<void> remove(String id);

  Future<void> toggleFavourite(String id);

  /// Remembers the resume position and the speed for the next session.
  Future<void> saveProgress(
    String id, {
    required int positionMs,
    required int durationMs,
    int? speedPermille,
    bool played = false,
  });

  Future<void> setSpeed(String id, int speedPermille);
}
