import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// A wide window is the shape that used to throw "No Material widget found"
/// from every text field inside an editor. Each editor the shell can open is
/// opened here at that width, and has to build a real field with no exception.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  for (final label in <String>[
    'مهمة',
    'إضافة مصروف',
    'إضافة دخل',
    'موعد',
    'ملاحظة',
  ]) {
    testWidgets('the $label editor opens a text field on a wide screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(2800, 1800);
      tester.view.devicePixelRatio = 2.0;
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

      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();

      // The dashboard's quick actions carry two of these labels too, so the
      // tap is scoped to the sheet that just opened.
      final sheet = find.ancestor(
        of: find.text('اختار اللي عايز تضيفه'),
        matching: find.byType(BottomSheet),
      );
      await tester.tap(
        find.descendant(of: sheet, matching: find.text(label)).first,
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(EditableText),
        findsWidgets,
        reason: 'the $label editor has to open a field a person can type in',
      );
      expect(
        find.byType(ErrorWidget),
        findsNothing,
        reason: 'the $label editor has to build, not report a red box',
      );
      expect(tester.takeException(), isNull);
    });
  }
}
