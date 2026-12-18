import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:drift/native.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_task_repository.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/features/tasks/task_board_page.dart';
import 'package:material_ui/material_ui.dart';

/// The board as the app opens it, over a real database.
void main() {
  late AppDatabase db;
  late DriftTaskRepository tasks;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const TaskBoardPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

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
