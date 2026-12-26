import 'task_item.dart';

/// Where a task belongs in a list, as one number.
///
/// The date decides the group and nothing else does: a high-priority task with
/// no date still sits below a normal task that is due today, because the date
/// is what makes a task due and priority only says how much it matters among
/// tasks that are due the same way.
int taskGroupRank(TaskItem task, DateTime now) {
  if (task.status != TaskStatus.open) return 5; // done or cancelled, last
  final due = task.dueAt;
  if (due == null) return 4; // no date: after everything that has one
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(due.year, due.month, due.day);
  if (day.isBefore(today)) return 1; // late
  if (day.isAtSameMomentAs(today)) return 2; // due today
  return 3; // upcoming
}

/// Late, then due today, then upcoming, then undated, then done; inside a group
/// the higher priority comes first, then the earlier date, then the newer task.
int compareTasks(TaskItem a, TaskItem b, DateTime now) {
  final rank = taskGroupRank(a, now).compareTo(taskGroupRank(b, now));
  if (rank != 0) return rank;

  // TaskPriority is declared low, normal, high: the index runs the other way
  // from how the user reads it.
  final priority = b.priority.index.compareTo(a.priority.index);
  if (priority != 0) return priority;

  final aDue = a.dueAt;
  final bDue = b.dueAt;
  if (aDue != null && bDue != null) {
    final byDue = aDue.compareTo(bDue);
    if (byDue != 0) return byDue;
  } else if (aDue != null) {
    return -1;
  } else if (bDue != null) {
    return 1;
  }

  return b.createdAt.compareTo(a.createdAt);
}

/// The list as the user sees it. Sorted on its own copy so the caller's list is
/// left alone.
List<TaskItem> sortTasks(List<TaskItem> tasks, DateTime now) {
  final sorted = List<TaskItem>.of(tasks);
  sorted.sort((a, b) => compareTasks(a, b, now));
  return List<TaskItem>.unmodifiable(sorted);
}
