import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/design/design.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:material_ui/material_ui.dart';

/// The shell keeps five tabs; every other section is behind the tools sheet.
/// The tests drive the real route instead of tapping a label that no longer
/// sits in the bar.
Future<void> openSection(WidgetTester tester, String label) async {
  await tester.tap(find.byIcon(Icons.grid_view_outlined));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;

  final fixedNow = DateTime(2026, 12, 17, 10, 30);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-cash',
        name: 'المحفظة النقدية',
        type: AccountType.cash,
        openingBalanceMinor: 500000,
        currency: 'EGP',
        createdAt: fixedNow,
        updatedAt: fixedNow,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpApp(WidgetTester tester, {Size size = const Size(412, 915)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // Unmount the app before the test ends so no ticker or timer outlives it.
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
          todayProvider.overrideWithValue(fixedNow),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String texts(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .where((d) => d.isNotEmpty)
      .join(' | ');

  testWidgets('probe expense save', (tester) async {
    await pumpApp(tester);
    await openSection(tester, 'المالية');
    await tester.tap(find.text('حركة جديدة'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '150.50');
    await tester.tap(find.text('اختر التصنيف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طعام ومشروبات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    print('PROBE-AFTER-SAVE: ' + texts(tester));
  });

  testWidgets('probe empty amount', (tester) async {
    await pumpApp(tester);
    await openSection(tester, 'المالية');
    await tester.tap(find.text('حركة جديدة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    print('PROBE-EMPTY: ' + texts(tester));
  });

  testWidgets('probe task create', (tester) async {
    await pumpApp(tester);
    await openSection(tester, 'المهام');
    await tester.tap(find.text('مهمة جديدة').first);
    await tester.pumpAndSettle();
    print('PROBE-TASK-EDITOR: ' + texts(tester));
    await tester.enterText(find.byType(TextFormField).first, 'مراجعة الحسابات');
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    print('PROBE-TASK-SAVED: ' + texts(tester));
  });

  testWidgets('probe note create', (tester) async {
    await pumpApp(tester);
    await openSection(tester, 'الملاحظات والمهام');
    print('PROBE-NOTES: ' + texts(tester));
  });
}
