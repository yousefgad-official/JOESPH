import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// The habits card's "view all" opened the health screen.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('view all on the habits card opens the tasks section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1400);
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

    // The habits card's own button: the last "view all" on the home screen.
    final viewAll = find.text('عرض الكل');
    expect(viewAll, findsWidgets);
    await tester.tap(viewAll.last);
    await tester.pumpAndSettle();

    expect(
      find.text('العادات'),
      findsWidgets,
      reason: 'habits are a tab of the tasks section, not of health',
    );
    expect(find.text('الأدوية'), findsNothing);
  });
}
