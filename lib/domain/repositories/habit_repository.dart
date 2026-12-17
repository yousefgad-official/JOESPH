import '../models/habit.dart';

/// Habits and their daily log.
abstract class HabitRepository {
  Stream<List<Habit>> watchHabits();

  Stream<List<HabitLog>> watchLogs();

  Future<void> saveHabit(Habit habit);

  Future<void> deleteHabit(String id);

  Future<void> setArchived(String id, bool archived);

  /// Records or clears one day for a habit.
  Future<void> setDone(String habitId, String day, bool done);
}
