import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_medication_repository.dart';
import 'package:joesph/domain/models/medication.dart';
import 'package:material_ui/material_ui.dart';

/// The health section, driven through the real app shell.
void main() {
  late AppDatabase db;
  late DriftMedicationRepository medications;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    medications = DriftMedicationRepository(db);
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1200);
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

  testWidgets('tapping a recorded dose twice clears it', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('الصحة').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('دواء جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'أموكسيسيلين');
    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();

    // The default schedule is two doses a day; the first chip is the morning.
    await tester.tap(find.text('08:00').first);
    await tester.pumpAndSettle();
    // The write is a real database call behind the tap; give it a moment in
    // real time before reading it back.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(
      (await medications.watchLogs().first).single.status,
      DoseStatus.taken,
      reason: 'the first tap records the dose as taken',
    );

    // The same tap again is an undo. It used to record a skipped dose instead,
    // which turned a taken dose into a missed one.
    await tester.tap(find.text('08:00').first);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(
      await medications.watchLogs().first,
      isEmpty,
      reason: 'the second tap clears the answer instead of recording a skip',
    );
  });
}
