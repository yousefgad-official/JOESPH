import 'package:drift/drift.dart';

import '../../domain/models/calendar_event.dart';
import '../../domain/repositories/event_repository.dart';
import '../db/app_database.dart';

class DriftEventRepository implements EventRepository {
  DriftEventRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<CalendarEvent>> watchRange(DateTime from, DateTime to) {
    final select = _db.select(_db.events)
      ..where((t) => t.endsAt.isBiggerOrEqualValue(from))
      ..where((t) => t.startsAt.isSmallerThanValue(to))
      ..orderBy([(t) => OrderingTerm.asc(t.startsAt)]);
    return select.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<CalendarEvent?> findById(String id) async {
    final row = await (_db.select(
      _db.events,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(CalendarEvent event) async {
    await _db
        .into(_db.events)
        .insertOnConflictUpdate(
          EventsCompanion.insert(
            id: event.id,
            title: event.title,
            startsAt: event.startsAt,
            endsAt: event.endsAt,
            createdAt: event.createdAt,
            updatedAt: event.updatedAt,
            notes: Value(event.notes),
            location: Value(event.location),
            allDay: Value(event.allDay),
            reminderMinutesBefore: Value(event.reminderMinutesBefore),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.events)..where((t) => t.id.equals(id))).go();
  }

  CalendarEvent _toDomain(EventRow row) => CalendarEvent(
    id: row.id,
    title: row.title,
    notes: row.notes,
    location: row.location,
    startsAt: row.startsAt,
    endsAt: row.endsAt,
    allDay: row.allDay,
    reminderMinutesBefore: row.reminderMinutesBefore,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
