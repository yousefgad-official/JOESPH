import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/habit.dart';
import '../../domain/repositories/habit_repository.dart';
import '../db/app_database.dart';

/// Habits in the same local database as everything else.
class DriftHabitRepository implements HabitRepository {
  DriftHabitRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Habit>> watchHabits() {
    final query = _db.select(_db.habits)
      ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => Habit(
              id: row.id,
              name: row.name,
              schedule: row.schedule,
              reminderMinutes: row.reminderMinutes,
              archived: row.archived,
              createdAt: row.createdAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Stream<List<HabitLog>> watchLogs() {
    final query = _db.select(_db.habitLogs);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => HabitLog(
              id: row.id,
              habitId: row.habitId,
              day: row.day,
              done: row.done,
              createdAt: row.createdAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<void> saveHabit(Habit habit) {
    return _db.into(_db.habits).insertOnConflictUpdate(
      HabitsCompanion.insert(
        id: habit.id,
        name: habit.name,
        schedule: habit.schedule,
        reminderMinutes: Value(habit.reminderMinutes),
        archived: Value(habit.archived),
        createdAt: habit.createdAt,
      ),
    );
  }

  @override
  Future<void> deleteHabit(String id) async {
    await (_db.delete(_db.habitLogs)..where((t) => t.habitId.equals(id))).go();
    await (_db.delete(_db.habits)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setArchived(String id, bool archived) {
    return (_db.update(_db.habits)..where((t) => t.id.equals(id)))
        .write(HabitsCompanion(archived: Value(archived)));
  }

  @override
  Future<void> setDone(String habitId, String day, bool done) async {
    final existing = await (_db.select(_db.habitLogs)
          ..where((t) => t.habitId.equals(habitId) & t.day.equals(day)))
        .getSingleOrNull();
    if (!done) {
      if (existing != null) {
        await (_db.delete(_db.habitLogs)
              ..where((t) => t.id.equals(existing.id)))
            .go();
      }
      return;
    }
    if (existing != null) return;
    await _db.into(_db.habitLogs).insert(
      HabitLogsCompanion.insert(
        id: const Uuid().v4(),
        habitId: habitId,
        day: day,
        createdAt: DateTime.now(),
      ),
    );
  }
}
