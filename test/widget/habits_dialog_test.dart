import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// NOTE for whoever writes the next widget test here: a page built on its own
/// inside a bare MaterialApp throws while building its text fields (seen with
/// the assistant's message box). Open screens through the real shell, the way
/// every passing widget test in this folder does, and scroll the target into
/// the tree before tapping it.
///
/// Read the database with select(...).get(), never with a watch stream: a
/// drift stream schedules its update on a timer, and a timer never fires while
/// a test awaits, so the await hangs until the whole suite times out.

/// Saving a habit used to close the dialog and do nothing when the name was
/// empty: the button looked broken. It has to say what is missing and stay
/// open, then save once the name is there.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('saving a habit with no name says why and keeps the dialog', (
    tester,
  ) async {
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

    await tester.tap(find.text('الملاحظات والمهام').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('العادات').first);
    await tester.pumpAndSettle();

    final addHabit = find.text('عادة جديدة');
    expect(addHabit, findsOneWidget, reason: 'the habits tab starts empty');
    await tester.ensureVisible(addHabit);
    await tester.pumpAndSettle();
    await tester.tap(addHabit);
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'حفظ');
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(
      find.byType(AlertDialog),
      findsOneWidget,
      reason: 'the dialog stays open so the name can be typed',
    );
    expect(find.text('اكتب اسم للعادة أول.'), findsOneWidget);
    expect(await db.select(db.habits).get(), isEmpty);

    await tester.enterText(find.byType(TextField).last, 'قراءة');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    final habits = await db.select(db.habits).get();
    expect(habits, hasLength(1));
    expect(habits.single.name, 'قراءة');
  });
}
