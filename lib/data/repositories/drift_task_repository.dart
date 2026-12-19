import 'package:drift/drift.dart';

import '../../domain/models/task_item.dart';
import '../../domain/models/task_ordering.dart';
import '../../domain/repositories/task_repository.dart';
import '../db/app_database.dart';

class DriftTaskRepository implements TaskRepository {
  DriftTaskRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<TaskItem>> watch({
    TaskView view = TaskView.today,
    String? projectId,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final select = _db.select(_db.taskEntries);

    switch (view) {
      case TaskView.today:
        // Today holds what is due today, what is late, and what has no date at
        // all - a task without a date must not disappear.
        select.where((t) => t.status.equalsValue(TaskStatus.open));
        select.where(
          (t) => t.dueAt.isNull() | t.dueAt.isSmallerThanValue(tomorrow),
        );
      case TaskView.upcoming:
        select.where((t) => t.status.equalsValue(TaskStatus.open));
        select.where((t) => t.dueAt.isBiggerOrEqualValue(tomorrow));
      case TaskView.overdue:
        select.where((t) => t.status.equalsValue(TaskStatus.open));
        select.where((t) => t.dueAt.isSmallerThanValue(today));
      case TaskView.all:
        select.where((t) => t.status.equalsValue(TaskStatus.open));
      case TaskView.completed:
        select.where((t) => t.status.equalsValue(TaskStatus.done));
    }
    if (projectId != null) {
      select.where((t) => t.projectId.equals(projectId));
    }

    // The order the user reads is worked out in one place (task_ordering.dart):
    // late, due today, upcoming, undated, done. The database cannot express it
    // as plain column order, because an undated task has to come after a dated
    // one and SQLite sorts NULL first.
    return select.watch().map(
      (rows) => sortTasks(rows.map(_toDomain).toList(growable: false), now),
    );
  }

  @override
  Stream<List<TaskItem>> watchEverything({String? projectId}) {
    final select = _db.select(_db.taskEntries);
    if (projectId != null) {
      select.where((t) => t.projectId.equals(projectId));
    }
    return select.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Stream<List<TaskItem>> watchSubtasks(String parentId) {
    final select = _db.select(_db.taskEntries)
      ..where((t) => t.parentId.equals(parentId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return select.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<TaskItem?> findById(String id) async {
    final row = await (_db.select(
      _db.taskEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(TaskItem task) async {
    await _db
        .into(_db.taskEntries)
        .insertOnConflictUpdate(
          TaskEntriesCompanion.insert(
            id: task.id,
            title: task.title,
            priority: task.priority,
            status: task.status,
            createdAt: task.createdAt,
            updatedAt: task.updatedAt,
            notes: Value(task.notes),
            projectId: Value(task.projectId),
            parentId: Value(task.parentId),
            dueAt: Value(task.dueAt),
            completedAt: Value(task.completedAt),
          ),
        );
  }

  @override
  Future<void> setStatus(String id, TaskStatus status) async {
    await (_db.update(_db.taskEntries)..where((t) => t.id.equals(id))).write(
      TaskEntriesCompanion(
        status: Value(status),
        completedAt: Value(
          status == TaskStatus.done ? DateTime.now() : null,
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> delete(String id) async {
    // One write: a kill between the two deletes left the children gone and the
    // parent still on screen.
    await _db.transaction(() async {
      await (_db.delete(_db.taskEntries)..where((t) => t.parentId.equals(id)))
          .go();
      await (_db.delete(_db.taskEntries)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Stream<List<Project>> watchProjects() {
    final select = _db.select(_db.projects)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return select.watch().map(
      (rows) => rows
          .map(
            (row) => Project(
              id: row.id,
              name: row.name,
              colorHex: row.colorHex,
              archived: row.archived,
              createdAt: row.createdAt,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<void> saveProject(Project project) async {
    await _db
        .into(_db.projects)
        .insertOnConflictUpdate(
          ProjectsCompanion.insert(
            id: project.id,
            name: project.name,
            createdAt: project.createdAt,
            colorHex: Value(project.colorHex),
            archived: Value(project.archived),
          ),
        );
  }

  @override
  Future<void> deleteProject(String id) async {
    await (_db.update(_db.taskEntries)..where((t) => t.projectId.equals(id)))
        .write(const TaskEntriesCompanion(projectId: Value(null)));
    await (_db.delete(_db.projects)..where((t) => t.id.equals(id))).go();
  }

  TaskItem _toDomain(TaskRow row) => TaskItem(
    id: row.id,
    title: row.title,
    notes: row.notes,
    projectId: row.projectId,
    parentId: row.parentId,
    priority: row.priority,
    status: row.status,
    dueAt: row.dueAt,
    completedAt: row.completedAt,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
