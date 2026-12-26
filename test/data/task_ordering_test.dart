import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/repositories/task_repository.dart';

/// A task list that puts every task without a date at the top is not sorted by
/// what is due: it is sorted by what the database does with a null. These tests
/// pin the order the user reads: late, due today, upcoming, no date, done.
void main() {
  late AppDatabase db;
  late DriftTaskRepository tasks;
  final now = DateTime(2026, 12, 17, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tasks = DriftTaskRepository(db);
  });

  tearDown(() => db.close());

  TaskItem task(
    String id,
    DateTime? due, {
    TaskPriority priority = TaskPriority.normal,
    TaskStatus status = TaskStatus.open,
    int createdMinutesAgo = 0,
  }) {
    return TaskItem(
      id: id,
      title: id,
      priority: priority,
      status: status,
      dueAt: due,
      createdAt: now.subtract(Duration(minutes: createdMinutesAgo)),
      updatedAt: now,
    );
  }

  test('a task with no date comes after every dated one', () async {
    await tasks.save(task('undated-high', null, priority: TaskPriority.high));
    await tasks.save(task('today-normal', DateTime(2026, 12, 17)));
    await tasks.save(task('late', DateTime(2026, 12, 10)));
    await tasks.save(
      task('today-high', DateTime(2026, 12, 17, 18), priority: TaskPriority.high),
    );

    final list = await tasks.watch(view: TaskView.today, now: now).first;

    expect(
      list.map((item) => item.id).toList(),
      ['late', 'today-high', 'today-normal', 'undated-high'],
      reason:
          'late first, then today by priority, and the undated task last even '
          'though its priority is high',
    );
  });

  test('the earlier date wins inside one priority', () async {
    await tasks.save(task('upcoming-late', DateTime(2026, 12, 22)));
    await tasks.save(task('upcoming-soon', DateTime(2026, 12, 19)));

    final list = await tasks.watch(view: TaskView.upcoming, now: now).first;

    expect(list.map((item) => item.id).toList(), [
      'upcoming-soon',
      'upcoming-late',
    ]);
  });

  test('a task without a date is still in the today view', () async {
    await tasks.save(task('undated', null));

    final list = await tasks.watch(view: TaskView.today, now: now).first;

    expect(list.map((item) => item.id).toList(), ['undated']);
  });
}
