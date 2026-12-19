import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';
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
  Future<int> notes() async => (await db.select(db.notes).get()).length;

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
    // The day list comes off a drift stream: a stream read is real async
    // work, so it needs real time and not only pumped frames. A fixed pause
    // is a guess that passes on a fast machine and fails on a slow one, so
    // wait for the row itself.
    for (var attempt = 0; attempt < 40; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      if (find.text('زيارة الطبيب').evaluate().isNotEmpty) break;
    }
    expect(await events(), 1);
    expect(
      find.text('زيارة الطبيب'),
      findsWidgets,
      reason: 'the saved event has to reach the day list',
    );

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

    // The row, not the header's new-event action above it: the row can sit
    // below the fold, and a tap on an off-screen widget lands somewhere else
    // without any error at all.
    final row = find
        .ancestor(
          of: find.text('زيارة الطبيب'),
          matching: find.byType(InkWell),
        )
        .first;
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(
      find.byIcon(Icons.delete_outline),
      findsOneWidget,
      reason: 'the row opens the saved event, which is what can be deleted',
    );

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('زيارة الطبيب'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(await events(), 1, reason: 'cancelling keeps the event');

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await events(), 0, reason: 'answering yes deletes it');
  });

  testWidgets('a permanent note delete asks first', (tester) async {
    final now = DateTime(2026, 12, 19, 9);
    final noteRepo = DriftNoteRepository(db);
    await noteRepo.save(
      Note(
        id: 'n1',
        title: 'كلمات سر قديمة',
        body: 'ما تستخدمهاش',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await noteRepo.moveToTrash('n1');

    await openApp(tester);
    await tester.tap(find.text('الملاحظات والمهام').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('سلة المهملات').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('كلمات سر قديمة').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف نهائي'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('حذف')),
    );
    await tester.pumpAndSettle();
    // The editor autosaves on a debounce, and that save is an upsert: a write
    // landing after the delete put the note straight back. Let a full cycle
    // pass before believing it is gone.
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(await notes(), 0, reason: 'a permanent delete stays deleted');
  });
}
