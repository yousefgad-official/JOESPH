import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/medication.dart';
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

/// The health section, driven through the real app shell.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('tapping a recorded dose twice clears it', (tester) async {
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

    await tester.tap(find.text('الصحة').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('دواء جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'أموكسيسيلين');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ').last);
    await tester.pumpAndSettle();

    // The default schedule is two doses a day; the first chip is the morning.
    final morning = find.text('08:00').first;
    await tester.ensureVisible(morning);
    await tester.pumpAndSettle();

    await tester.tap(morning);
    // The write is a real database call behind the tap.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final afterTap = await db.select(db.medicationLogs).get();
    expect(
      afterTap.single.status,
      DoseStatus.taken.name,
      reason: 'the first tap records the dose as taken',
    );

    // The same tap again is an undo. It used to record a skipped dose instead,
    // which turned a taken dose into a missed one.
    await tester.tap(morning);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      await db.select(db.medicationLogs).get(),
      isEmpty,
      reason: 'the second tap clears the answer instead of recording a skip',
    );
  });
}
