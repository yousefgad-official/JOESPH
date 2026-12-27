import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/format/dates.dart';
import '../../domain/models/tasbeeh.dart';
import '../../domain/repositories/worship_repository.dart';
import '../db/app_database.dart';

class DriftWorshipRepository implements WorshipRepository {
  DriftWorshipRepository(this._db);

  final AppDatabase _db;

  String _key(DateTime day) => Dates.dayKey(day);

  @override
  Stream<Map<String, int>> watchDay(DateTime day) {
    final key = _key(day);
    final query = _db.select(_db.adhkarProgress)
      ..where((t) => t.day.equals(key));
    return query.watch().map(
      (rows) => {for (final row in rows) row.dhikrId: row.count},
    );
  }

  @override
  Stream<Set<String>> watchFavourites() {
    final query = _db.select(_db.adhkarFavourites);
    return query.watch().map((rows) => {for (final row in rows) row.dhikrId});
  }

  @override
  Future<void> incrementDhikr(
    String dhikrId,
    DateTime day, {
    String session = '',
  }) async {
    final key = _key(day);
    // One row per dhikr per session: the morning reading and the evening one
    // are the same texts, and counting them in one row made the evening start
    // already finished.
    final storedId = WorshipRepository.sessionKey(dhikrId, session);
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.adhkarProgress)
                ..where((t) => t.dhikrId.equals(storedId) & t.day.equals(key)))
              .getSingleOrNull();
      final now = DateTime.now();
      if (existing == null) {
        await _db
            .into(_db.adhkarProgress)
            .insert(
              AdhkarProgressCompanion.insert(
                dhikrId: storedId,
                day: key,
                count: const Value(1),
                updatedAt: now,
              ),
            );
      } else {
        await (_db.update(
          _db.adhkarProgress,
        )..where((t) => t.dhikrId.equals(storedId) & t.day.equals(key))).write(
          AdhkarProgressCompanion(
            count: Value(existing.count + 1),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  @override
  Future<void> resetDay(DateTime day) async {
    final key = _key(day);
    await (_db.delete(
      _db.adhkarProgress,
    )..where((t) => t.day.equals(key))).go();
  }

  @override
  Future<void> toggleFavourite(String dhikrId) async {
    final existing = await (_db.select(
      _db.adhkarFavourites,
    )..where((t) => t.dhikrId.equals(dhikrId))).getSingleOrNull();
    if (existing == null) {
      await _db
          .into(_db.adhkarFavourites)
          .insert(
            AdhkarFavouritesCompanion.insert(
              dhikrId: dhikrId,
              createdAt: DateTime.now(),
            ),
          );
    } else {
      await (_db.delete(
        _db.adhkarFavourites,
      )..where((t) => t.dhikrId.equals(dhikrId))).go();
    }
  }

  Future<TasbeehStateRow> _ensureState() async {
    final existing = await _db.select(_db.tasbeehStates).getSingleOrNull();
    if (existing != null) return existing;
    await _db
        .into(_db.tasbeehStates)
        .insert(
          TasbeehStatesCompanion.insert(
            target: const Value(33),
            count: const Value(0),
            lifetime: const Value(0),
            updatedAt: DateTime.now(),
          ),
        );
    return _db.select(_db.tasbeehStates).getSingle();
  }

  TasbeehState _toState(TasbeehStateRow row) => TasbeehState(
    target: row.target,
    count: row.count,
    lifetime: row.lifetime,
  );

  @override
  Stream<TasbeehState> watchTasbeeh() async* {
    await _ensureState();
    yield* _db.select(_db.tasbeehStates).watchSingle().map(_toState);
  }

  @override
  Future<void> setTarget(int target) async {
    final row = await _ensureState();
    await (_db.update(
      _db.tasbeehStates,
    )..where((t) => t.id.equals(row.id))).write(
      TasbeehStatesCompanion(
        target: Value(target),
        count: const Value(0),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<TasbeehState> incrementTasbeeh() async {
    final row = await _ensureState();
    final next = row.count + 1;
    final complete = next >= row.target;
    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(
        _db.tasbeehStates,
      )..where((t) => t.id.equals(row.id))).write(
        TasbeehStatesCompanion(
          count: Value(complete ? 0 : next),
          lifetime: Value(row.lifetime + 1),
          updatedAt: Value(now),
        ),
      );
      if (complete) {
        await _db
            .into(_db.tasbeehSessions)
            .insert(
              TasbeehSessionsCompanion.insert(
                id: const Uuid().v4(),
                target: row.target,
                count: next,
                finishedAt: now,
              ),
            );
      }
    });
    return TasbeehState(
      target: row.target,
      count: complete ? 0 : next,
      lifetime: row.lifetime + 1,
    );
  }

  @override
  /// Ends the current round and starts a new one.
  ///
  /// A round that already has counts in it is written into the sessions list
  /// before the counter is cleared, so the number the user was watching is not
  /// thrown away silently: it moves to «الجلسات», and the lifetime total keeps
  /// counting from where it was.
  Future<void> resetTasbeeh() async {
    final row = await _ensureState();
    final now = DateTime.now();
    await _db.transaction(() async {
      if (row.count > 0) {
        await _db
            .into(_db.tasbeehSessions)
            .insert(
              TasbeehSessionsCompanion.insert(
                id: const Uuid().v4(),
                target: row.target,
                count: row.count,
                finishedAt: now,
              ),
            );
      }
      await (_db.update(
        _db.tasbeehStates,
      )..where((t) => t.id.equals(row.id))).write(
        TasbeehStatesCompanion(count: const Value(0), updatedAt: Value(now)),
      );
    });
  }

  @override
  Stream<List<TasbeehSession>> watchSessions({int limit = 10}) {
    final query = _db.select(_db.tasbeehSessions)
      ..orderBy([(t) => OrderingTerm.desc(t.finishedAt)])
      ..limit(limit);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => TasbeehSession(
              id: row.id,
              target: row.target,
              count: row.count,
              finishedAt: row.finishedAt,
            ),
          )
          .toList(),
    );
  }
}
