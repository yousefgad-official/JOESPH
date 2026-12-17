import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/domain/models/task_item.dart';
import 'package:joesph/features/tasks/task_board_page.dart';
import 'package:material_ui/material_ui.dart';

TaskItem task(String id, String title, {TaskStatus status = TaskStatus.open}) {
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

void main() {
  Future<List<(TaskItem, TaskStatus)>> pumpBoard(
    WidgetTester tester,
    List<TaskItem> tasks,
  ) async {
    final moves = <(TaskItem, TaskStatus)>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: TaskBoard(
            tasks: tasks,
            onMove: (item, status) => moves.add((item, status)),
            onOpen: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return moves;
  }

  testWidgets('every status gets a column, and the cards land in the right one', (
    tester,
  ) async {
    await pumpBoard(tester, [
      task('1', 'مراجعة الحسابات'),
      task('2', 'دفع الفاتورة', status: TaskStatus.done),
      task('3', 'مكالمة', status: TaskStatus.canceled),
    ]);
    for (final label in ['مفتوحة', 'خلصت', 'ملغية']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('مراجعة الحسابات'), findsOneWidget);
    expect(find.text('دفع الفاتورة'), findsOneWidget);
  });

  testWidgets('dragging a card onto another column asks for the move', (
    tester,
  ) async {
    final moves = await pumpBoard(tester, [task('1', 'مراجعة الحسابات')]);
    // Drag the card onto the "done" column by hand: a plain drag() can end on
    // the gap between two columns and never reach a drop target.
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('مراجعة الحسابات')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveTo(tester.getCenter(find.text('خلصت')));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(moves, hasLength(1));
    expect(moves.single.$1.id, '1');
    expect(moves.single.$2, TaskStatus.done);
  });
}
