import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_event_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/domain/repositories/note_repository.dart';
import 'package:joesph/domain/repositories/task_repository.dart';

void main() {
  late AppDatabase db;
  late DriftNoteRepository notes;
  late DriftTaskRepository tasks;
  late DriftEventRepository events;

  final now = DateTime(2026, 12, 17, 9);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    notes = DriftNoteRepository(db);
    tasks = DriftTaskRepository(db);
    events = DriftEventRepository(db);
  });

  tearDown(() async => db.close());

  Note note(String id, {String title = 'ملاحظة', String body = '', List<String> tags = const []}) =>
      Note(
        id: id,
        title: title,
        body: body,
        tags: tags,
        createdAt: now,
        updatedAt: now,
      );

  test('notes round-trip with tags, pinning and search', () async {
    await notes.save(note('n1', title: 'قائمة المشتريات', body: 'حليب وخبز', tags: ['بيت', 'مشتريات']));
    await notes.save(note('n2', title: 'أفكار', body: 'فكرة تطبيق'));

    final active = await notes.watch().first;
    expect(active.length, 2);

    final withTags = active.firstWhere((item) => item.id == 'n1');
    expect(withTags.tags.toSet(), {'بيت', 'مشتريات'});

    final searched = await notes.watch(query: 'حليب').first;
    expect(searched.single.id, 'n1');

    await notes.setFlags('n2', pinned: true);
    final pinnedFirst = await notes.watch().first;
    expect(pinnedFirst.first.id, 'n2');
  });

  test('trash hides a note, restore brings it back, purge removes it', () async {
    await notes.save(note('n1'));
    await notes.moveToTrash('n1');
    expect(await notes.watch().first, isEmpty);
    expect((await notes.watch(view: NoteView.trash).first).single.id, 'n1');

    await notes.restore('n1');
    expect((await notes.watch().first).single.id, 'n1');

    await notes.deletePermanently('n1');
    expect(await notes.watch(view: NoteView.trash).first, isEmpty);
  });

  test('task views separate today, upcoming, overdue and completed', () async {
    TaskItem task(String id, DateTime? due, {TaskStatus status = TaskStatus.open}) => TaskItem(
      id: id,
      title: id,
      dueAt: due,
      status: status,
      createdAt: now,
      updatedAt: now,
    );

    await tasks.save(task('today', DateTime(2026, 12, 17, 18)));
    await tasks.save(task('tomorrow', DateTime(2026, 12, 18, 9)));
    await tasks.save(task('overdue', DateTime(2026, 12, 15)));
    await tasks.save(task('done', DateTime(2026, 12, 17), status: TaskStatus.done));

    await tasks.save(task('undated', null));

    final todayView = await tasks.watch(view: TaskView.today, now: now).first;
    expect(todayView.map((t) => t.id).toSet(), {'today', 'overdue', 'undated'});

    final upcoming = await tasks.watch(view: TaskView.upcoming, now: now).first;
    expect(upcoming.map((t) => t.id), ['tomorrow']);

    final overdue = await tasks.watch(view: TaskView.overdue, now: now).first;
    expect(overdue.map((t) => t.id), ['overdue']);

    final completed = await tasks.watch(view: TaskView.completed, now: now).first;
    expect(completed.map((t) => t.id), ['done']);
  });

  test('completing a task stamps the completion time', () async {
    await tasks.save(
      TaskItem(id: 't1', title: 'مهمة', createdAt: now, updatedAt: now),
    );
    await tasks.setStatus('t1', TaskStatus.done);
    final stored = await tasks.findById('t1');
    expect(stored!.status, TaskStatus.done);
    expect(stored.completedAt, isNotNull);
  });

  test('events are returned for the range that contains them', () async {
    await events.save(
      CalendarEvent(
        id: 'e1',
        title: 'موعد',
        startsAt: DateTime(2026, 12, 20, 10),
        endsAt: DateTime(2026, 12, 20, 11),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await events.save(
      CalendarEvent(
        id: 'e2',
        title: 'بعيد',
        startsAt: DateTime(2027, 2, 2, 10),
        endsAt: DateTime(2027, 2, 2, 11),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final december = await events
        .watchRange(DateTime(2026, 12, 1), DateTime(2027, 1, 1))
        .first;
    expect(december.map((e) => e.id), ['e1']);
  });
}
