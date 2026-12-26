/// A habit and how it is going.
class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.schedule,
    this.reminderMinutes,
    this.archived = false,
    required this.createdAt,
  });

  final String id;
  final String name;

  /// Seven characters, Monday first. '1' means the habit is expected that day.
  final String schedule;
  final int? reminderMinutes;
  final bool archived;
  final DateTime createdAt;

  /// Whether the habit is expected on [day] (Monday is 1 in DateTime.weekday).
  bool expectedOn(DateTime day) {
    final index = day.weekday - 1;
    if (index < 0 || index >= schedule.length) return false;
    return schedule[index] == '1';
  }

  int get daysPerWeek => schedule.split('').where((c) => c == '1').length;
}

/// One habit's day: kept or not.
class HabitLog {
  const HabitLog({
    required this.id,
    required this.habitId,
    required this.day,
    required this.done,
    required this.createdAt,
  });

  final String id;
  final String habitId;
  final String day;
  final bool done;
  final DateTime createdAt;
}

/// What the habit screen needs for one habit: today's state and the streak.
class HabitSummary {
  const HabitSummary({
    required this.habit,
    required this.doneToday,
    required this.streak,
    required this.bestStreak,
    required this.lastTwentyEightDays,
  });

  final Habit habit;
  final bool doneToday;
  final int streak;
  final int bestStreak;

  /// The last 28 days, oldest first, true where the habit was kept.
  final List<bool> lastTwentyEightDays;

  int get keptDays => lastTwentyEightDays.where((done) => done).length;
}
