import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_habit_repository.dart';
import 'package:joesph/domain/models/habit.dart';

void main() {
  late AppDatabase db;
  late DriftHabitRepository habits;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habits = DriftHabitRepository(db);
  });

  tearDown(() async => db.close());

  Habit habit({String schedule = '1111111'}) => Habit(
    id: 'h1',
    name: 'مشي',
    schedule: schedule,
    createdAt: DateTime(2026, 12, 1),
  );

  test('a habit is saved and read back', () async {
    await habits.saveHabit(habit());
    final all = await habits.watchHabits().first;
    expect(all.single.name, 'مشي');
    expect(all.single.daysPerWeek, 7);
  });

  test('marking a day twice keeps one row, and unmarking removes it', () async {
    await habits.saveHabit(habit());
    await habits.setDone('h1', '2026-12-17', true);
    await habits.setDone('h1', '2026-12-17', true);
    expect((await habits.watchLogs().first).length, 1);

    await habits.setDone('h1', '2026-12-17', false);
    expect(await habits.watchLogs().first, isEmpty);
  });

  test('the schedule decides which days a habit is expected', () {
    final weekdays = habit(schedule: '1111100');
    expect(weekdays.expectedOn(DateTime(2026, 12, 17)), isTrue); // Thursday
    expect(weekdays.expectedOn(DateTime(2026, 12, 19)), isFalse); // Saturday
    expect(weekdays.daysPerWeek, 5);
  });

  test('deleting a habit removes its log too', () async {
    await habits.saveHabit(habit());
    await habits.setDone('h1', '2026-12-17', true);
    await habits.deleteHabit('h1');
    expect(await habits.watchHabits().first, isEmpty);
    expect(await habits.watchLogs().first, isEmpty);
  });
}
