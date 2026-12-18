import '../models/task_item.dart';

enum TaskView { today, upcoming, overdue, all, completed }

abstract class TaskRepository {
  Stream<List<TaskItem>> watch({
    TaskView view = TaskView.today,
    String? projectId,
    required DateTime now,
  });

  /// Every task, whatever its status: the board draws a column per status, so
  /// a view that hides the finished ones leaves that column empty.
  Stream<List<TaskItem>> watchEverything({String? projectId});

  Stream<List<TaskItem>> watchSubtasks(String parentId);

  Future<TaskItem?> findById(String id);

  Future<void> save(TaskItem task);

  Future<void> setStatus(String id, TaskStatus status);

  Future<void> delete(String id);

  Stream<List<Project>> watchProjects();

  Future<void> saveProject(Project project);

  Future<void> deleteProject(String id);
}
