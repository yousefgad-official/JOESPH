import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/format/dates.dart';
import '../../domain/models/custom_dhikr.dart';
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
  @override
  Stream<List<CustomDhikr>> watchCustomDhikr() {
    final select = _db.select(_db.customAdhkar)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return select.watch().map(
      (rows) => [
        for (final row in rows)
          CustomDhikr(
            id: row.id,
            body: row.body,
            source: row.source,
            target: row.target,
            createdAt: row.createdAt,
          ),
      ],
    );
  }

  @override
  Future<void> saveCustomDhikr(CustomDhikr dhikr) async {
    await _db
        .into(_db.customAdhkar)
        .insertOnConflictUpdate(
          CustomAdhkarCompanion.insert(
            id: dhikr.id,
            body: dhikr.body,
            source: Value(dhikr.source),
            target: Value(dhikr.target),
            createdAt: dhikr.createdAt,
          ),
        );
  }

  @override
  Future<void> deleteCustomDhikr(String id) async {
    await (_db.delete(_db.customAdhkar)..where((t) => t.id.equals(id))).go();
  }

  @override
  Stream<List<TasbeehCounter>> watchCounters() {
    final select = _db.select(_db.tasbeehCounters)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return select.watch().map(
      (rows) => [
        for (final row in rows)
          TasbeehCounter(
            id: row.id,
            dhikrId: row.dhikrId,
            body: row.body,
            target: row.target,
            count: row.count,
            createdAt: row.createdAt,
          ),
      ],
    );
  }

  @override
  Future<TasbeehCounter> addCounter({
    String? dhikrId,
    required String body,
    int? target,
  }) async {
    final existing = await _db.select(_db.tasbeehCounters).get();
    for (final row in existing) {
      if (row.body.trim() == body.trim()) {
        return TasbeehCounter(
          id: row.id,
          dhikrId: row.dhikrId,
          body: row.body,
          target: row.target,
          count: row.count,
          createdAt: row.createdAt,
        );
      }
    }
    final counter = TasbeehCounter(
      id: const Uuid().v4(),
      dhikrId: dhikrId,
      body: body,
      target: target,
      count: 0,
      createdAt: DateTime.now(),
    );
    await _db
        .into(_db.tasbeehCounters)
        .insert(
          TasbeehCountersCompanion.insert(
            id: counter.id,
            dhikrId: Value(dhikrId),
            body: body,
            target: Value(target),
            createdAt: counter.createdAt,
          ),
        );
    return counter;
  }

  @override
  Future<TasbeehCounter> countOn(String counterId) async {
    final row = await (_db.select(
      _db.tasbeehCounters,
    )..where((t) => t.id.equals(counterId))).getSingleOrNull();
    if (row == null) throw StateError('no counter $counterId');
    final target = row.target;
    final next = row.count + 1;
    final done = target != null && next >= target;
    await _db.transaction(() async {
      await (_db.update(
        _db.tasbeehCounters,
      )..where((t) => t.id.equals(counterId))).write(
        TasbeehCountersCompanion(
          count: Value(done ? 0 : next),
          createdAt: Value(row.createdAt),
        ),
      );
      if (done) {
        await _db
            .into(_db.tasbeehSessions)
            .insert(
              TasbeehSessionsCompanion.insert(
                id: const Uuid().v4(),
                target: target,
                count: target,
                finishedAt: DateTime.now(),
              ),
            );
      }
      // The lifetime total stays what it was: one number for the whole app.
      final state = await _ensureState();
      await (_db.update(
        _db.tasbeehStates,
      )..where((t) => t.id.equals(state.id))).write(
        TasbeehStatesCompanion(
          lifetime: Value(state.lifetime + 1),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
    return TasbeehCounter(
      id: row.id,
      dhikrId: row.dhikrId,
      body: row.body,
      target: row.target,
      count: done ? 0 : next,
      createdAt: row.createdAt,
    );
  }

  @override
  Future<void> setCounterTarget(String counterId, int? target) async {
    await (_db.update(_db.tasbeehCounters)
          ..where((t) => t.id.equals(counterId)))
        .write(TasbeehCountersCompanion(target: Value(target)));
  }

  @override
  Future<void> removeCounter(String counterId) async {
    await (_db.delete(
      _db.tasbeehCounters,
    )..where((t) => t.id.equals(counterId))).go();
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
