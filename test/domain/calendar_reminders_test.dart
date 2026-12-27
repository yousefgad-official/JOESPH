import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:joesph/domain/models/task_item.dart';

/// Every reminder in the app shows in the app's calendar on its own date and
/// time, from one source of truth: a task is projected into the month, never
/// copied, so it cannot drift from the task or appear twice.
void main() {
  CalendarEvent event(String id, DateTime at) => CalendarEvent(
    id: id,
    title: 'event $id',
    startsAt: at,
    endsAt: at.add(const Duration(hours: 1)),
    createdAt: at,
    updatedAt: at,
  );

  TaskItem task(String id, DateTime? dueAt, {bool done = false}) => TaskItem(
    id: id,
    title: 'task $id',
    status: done ? TaskStatus.done : TaskStatus.open,
    createdAt: dueAt ?? DateTime(2026, 12, 1),
    updatedAt: dueAt ?? DateTime(2026, 12, 1),
    dueAt: dueAt,
    completedAt: done ? dueAt : null,
  );

  final from = DateTime(2026, 12, 1);
  final to = DateTime(2027, 1, 1);

  test('a task with a due time is on the calendar at that time', () {
    final due = DateTime(2026, 12, 27, 9, 30);
    final rows = mergeCalendarReminders(
      const <CalendarEvent>[],
      [task('t1', due)],
      from,
      to,
    );
    expect(rows, hasLength(1));
    expect(rows.single.id, 'task:t1');
    expect(rows.single.title, 'task t1');
    expect(rows.single.startsAt, due);
  });

  test('a task without a due time is not a reminder', () {
    final rows = mergeCalendarReminders(
      const <CalendarEvent>[],
      [task('t2', null)],
      from,
      to,
    );
    expect(rows, isEmpty);
  });

  test('a finished task leaves the calendar', () {
    final rows = mergeCalendarReminders(
      const <CalendarEvent>[],
      [task('t3', DateTime(2026, 12, 27, 9), done: true)],
      from,
      to,
    );
    expect(rows, isEmpty);
  });

  test('a task outside the month is not drawn in it', () {
    final rows = mergeCalendarReminders(
      const <CalendarEvent>[],
      [task('t4', DateTime(2027, 2, 2, 9))],
      from,
      to,
    );
    expect(rows, isEmpty);
  });

  test('events and task reminders sit in one list, in time order', () {
    final rows = mergeCalendarReminders(
      [event('e1', DateTime(2026, 12, 27, 12))],
      [
        task('t5', DateTime(2026, 12, 27, 8)),
        task('t6', DateTime(2026, 12, 27, 18)),
      ],
      from,
      to,
    );
    expect(rows.map((row) => row.startsAt.hour), [8, 12, 18]);
  });

  test('nothing is listed twice when a task and an event share a title', () {
    final at = DateTime(2026, 12, 27, 10);
    final rows = mergeCalendarReminders(
      [event('e2', at)],
      [task('t7', at)],
      from,
      to,
    );
    expect(rows, hasLength(2));
    expect(rows.map((row) => row.id).toSet(), {'e2', 'task:t7'});
  });
}
