import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// A task, an event and a note used to be deleted by one tap, for good.
/// These hold the two halves: cancel keeps the row, confirm removes it.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  Future<void> openApp(WidgetTester tester) async {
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
  }

  Future<int> tasks() async => (await db.select(db.taskEntries).get()).length;
  Future<int> events() async => (await db.select(db.events).get()).length;

  testWidgets('a task is not deleted until the question is answered', (
    tester,
  ) async {
    await openApp(tester);

    await tester.tap(find.text('المهام').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('مهمة جديدة').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'ادفع فاتورة النت');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ').last);
    await tester.pumpAndSettle();
    expect(await tasks(), 1);

    // Open it again and reach for the trash.
    await tester.tap(find.text('ادفع فاتورة النت').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('ادفع فاتورة النت'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(await tasks(), 1, reason: 'cancelling keeps the task');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await tasks(), 0, reason: 'answering yes deletes it');
  });

  testWidgets('an event is not deleted until the question is answered', (
    tester,
  ) async {
    await openApp(tester);

    await tester.tap(find.text('التقويم والتذكيرات').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('موعد جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'زيارة الطبيب');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ').last);
    await tester.pumpAndSettle();
    expect(await events(), 1);

    await tester.tap(find.text('زيارة الطبيب').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('زيارة الطبيب'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(await events(), 1, reason: 'cancelling keeps the event');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await events(), 0, reason: 'answering yes deletes it');
  });
}
