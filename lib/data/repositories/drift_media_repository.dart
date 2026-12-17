import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/media_item.dart';
import '../../domain/repositories/media_repository.dart';
import '../db/app_database.dart';

class DriftMediaRepository implements MediaRepository {
  DriftMediaRepository(this._db);

  final AppDatabase _db;

  MediaItem _toModel(MediaItemRow row) => MediaItem(
    id: row.id,
    path: row.path,
    title: row.title,
    kind: row.kind,
    durationMs: row.durationMs,
    positionMs: row.positionMs,
    speedPermille: row.speedPermille,
    favourite: row.favourite,
    playedCount: row.playedCount,
    addedAt: row.addedAt,
    lastPlayedAt: row.lastPlayedAt,
  );

  @override
  Stream<List<MediaItem>> watch({bool favouritesOnly = false}) {
    final query = _db.select(_db.mediaItems)
      ..orderBy([
        (t) => OrderingTerm.desc(t.lastPlayedAt),
        (t) => OrderingTerm.desc(t.addedAt),
      ]);
    if (favouritesOnly) {
      query.where((t) => t.favourite.equals(true));
    }
    return query.watch().map((rows) => rows.map(_toModel).toList());
  }

  @override
  Future<MediaItem> add({
    required String path,
    required String title,
    required MediaKind kind,
    int durationMs = 0,
  }) async {
    final existing =
        await (_db.select(_db.mediaItems)..where((t) => t.path.equals(path)))
            .getSingleOrNull();
    if (existing != null) return _toModel(existing);

    final id = const Uuid().v4();
    final now = DateTime.now();
    await _db
        .into(_db.mediaItems)
        .insert(
          MediaItemsCompanion.insert(
            id: id,
            path: path,
            title: title,
            kind: kind,
            durationMs: Value(durationMs),
            addedAt: now,
          ),
        );
    final row =
        await (_db.select(_db.mediaItems)..where((t) => t.id.equals(id)))
            .getSingle();
    return _toModel(row);
  }

  @override
  Future<void> remove(String id) async {
    await (_db.delete(_db.mediaItems)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> toggleFavourite(String id) async {
    final row =
        await (_db.select(_db.mediaItems)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
    if (row == null) return;
    await (_db.update(_db.mediaItems)..where((t) => t.id.equals(id))).write(
      MediaItemsCompanion(favourite: Value(!row.favourite)),
    );
  }

  @override
  Future<void> saveProgress(
    String id, {
    required int positionMs,
    required int durationMs,
    int? speedPermille,
    bool played = false,
  }) async {
    final row =
        await (_db.select(_db.mediaItems)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
    if (row == null) return;
    await (_db.update(_db.mediaItems)..where((t) => t.id.equals(id))).write(
      MediaItemsCompanion(
        positionMs: Value(positionMs),
        durationMs: Value(durationMs > 0 ? durationMs : row.durationMs),
        speedPermille: speedPermille == null
            ? const Value.absent()
            : Value(speedPermille),
        playedCount: Value(played ? row.playedCount + 1 : row.playedCount),
        lastPlayedAt: played ? Value(DateTime.now()) : const Value.absent(),
      ),
    );
  }

  @override
  Future<void> setSpeed(String id, int speedPermille) async {
    await (_db.update(_db.mediaItems)..where((t) => t.id.equals(id))).write(
      MediaItemsCompanion(speedPermille: Value(speedPermille)),
    );
  }
}
