import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:material_ui/material_ui.dart';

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

  testWidgets('opens in Arabic, right to left, with the brand in place', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(
      Directionality.of(tester.element(find.byType(Scaffold).first)),
      TextDirection.rtl,
    );
    expect(find.text('إجمالي الرصيد'), findsOneWidget);
    expect(find.text('دخل الشهر'), findsOneWidget);
    expect(find.text('مصروف الشهر'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('records an expense end to end through the real UI', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('المعاملات').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '150.50');
    await tester.tap(find.byIcon(Icons.sell_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طعام ومشروبات').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('تم حفظ المعاملة.'), findsOneWidget);
    expect(find.textContaining('150.50'), findsWidgets);
  });

  testWidgets('switches to the desktop shell on a wide window', (tester) async {
    await pumpApp(tester, size: const Size(1440, 900));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('إجمالي الرصيد'), findsOneWidget);
  });

  testWidgets('rejects an empty amount instead of saving nothing', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('المعاملات').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة معاملة').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('أدخل مبلغًا صحيحًا أكبر من صفر.'), findsOneWidget);
  });
}
