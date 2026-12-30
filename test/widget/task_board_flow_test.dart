import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:material_ui/material_ui.dart';

/// NOTE for whoever writes the next widget test here: a page built on its own
/// inside a bare MaterialApp throws while building its text fields (seen with
/// the assistant's message box). Open screens through the real shell, the way
/// every passing widget test in this folder does, and scroll the target into
/// the tree before tapping it.

/// The board as the app opens it: tasks section, then the board button. A
/// filter that hides finished tasks leaves the done column permanently empty.
void main() {
  late AppDatabase db;
  late DriftTaskRepository tasks;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    tasks = DriftTaskRepository(db);
  });

  tearDown(() async => db.close());

  TaskItem task(String id, String title, {required TaskStatus status}) {
    final now = DateTime(2026, 12, 17, 9);
    return TaskItem(
      id: id,
      title: title,
      priority: TaskPriority.normal,
      status: status,
      createdAt: now,
      updatedAt: now,
    );
  }

  testWidgets('a finished task reaches the board', (tester) async {
    await tasks.save(task('1', 'دفع الفاتورة', status: TaskStatus.done));
    await tasks.save(task('2', 'مراجعة الحسابات', status: TaskStatus.open));

    tester.view.physicalSize = const Size(1440, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The tasks section of its own, not the tab inside notes: the board button
    // is drawn only where the screen is the tasks screen.
    await tester.tap(find.text('المهام').first);
    await tester.pumpAndSettle();

    // The board has its own button in the tasks header now; the "all tasks"
    // filter it used to hide behind is gone.
    final boardButton = find.byTooltip('لوحة المهام').first;
    await tester.tap(boardButton);
    await tester.pumpAndSettle();
    expect(
      find.text('لوحة المهام'),
      findsOneWidget,
      reason: 'the board button opens the board',
    );

    expect(find.text('مراجعة الحسابات'), findsOneWidget);
    expect(
      find.text('دفع الفاتورة'),
      findsOneWidget,
      reason:
          'the board draws a column per status; a filter that hides finished '
          'tasks leaves the done column permanently empty',
    );
  });
}
