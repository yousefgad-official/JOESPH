enum TaskPriority { low, normal, high }

enum TaskStatus { open, done, canceled }

class Project {
  const Project({
    required this.id,
    required this.name,
    required this.colorHex,
    this.archived = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String colorHex;
  final bool archived;
  final DateTime createdAt;
}

/// A task. `parentId` makes it a subtask of another task.
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    this.notes,
    this.projectId,
    this.parentId,
    this.priority = TaskPriority.normal,
    this.status = TaskStatus.open,
    this.dueAt,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? notes;
  final String? projectId;
  final String? parentId;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? dueAt;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isDone => status == TaskStatus.done;

  bool isOverdue(DateTime now) =>
      !isDone && dueAt != null && dueAt!.isBefore(DateTime(now.year, now.month, now.day));

  bool isDueOn(DateTime day) =>
      dueAt != null &&
      dueAt!.year == day.year &&
      dueAt!.month == day.month &&
      dueAt!.day == day.day;

  TaskItem copyWith({
    String? title,
    String? notes,
    String? projectId,
    bool clearProject = false,
    String? parentId,
    TaskPriority? priority,
    TaskStatus? status,
    DateTime? dueAt,
    bool clearDue = false,
    DateTime? completedAt,
    bool clearCompleted = false,
    DateTime? updatedAt,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      projectId: clearProject ? null : (projectId ?? this.projectId),
      parentId: parentId ?? this.parentId,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      dueAt: clearDue ? null : (dueAt ?? this.dueAt),
      completedAt: clearCompleted ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
