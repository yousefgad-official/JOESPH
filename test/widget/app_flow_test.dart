import 'package:drift/native.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/design/design.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/features/common/page_scaffold.dart';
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

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(412, 915),
  }) async {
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
    // The redesigned dashboard names what it holds with its own labels, and
    // the shell draws its own bar and rail. The two sides it shows are the
    // balance and what the month has spent; income is not a card of its own.
    expect(find.text('الرصيد'), findsOneWidget);
    expect(find.text('مصروف الشهر'), findsOneWidget);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('the header carries the scanner and nothing else', (
    tester,
  ) async {
    await pumpApp(tester);

    final page = find.byType(PageScaffold);
    final greeting = find.text(
      const AppStrings(Locale('ar')).t('greetingMorning'),
    );
    final scanner = find.descendant(
      of: page,
      matching: find.byIcon(Icons.qr_code_scanner_outlined),
    );
    expect(page, findsOneWidget);
    expect(greeting, findsOneWidget);
    expect(scanner, findsOneWidget);

    // The gear and the grid that used to sit beside it repeated what the
    // bottom bar already offers, and the owner asked for the scanner alone.
    expect(
      find.descendant(of: page, matching: find.byIcon(Icons.settings_outlined)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: page,
        matching: find.byIcon(Icons.dashboard_customize_outlined),
      ),
      findsNothing,
    );

    // The scanner sits on the greeting's line, at the far edge of the row.
    final greetingRect = tester.getRect(greeting);
    final scannerRect = tester.getRect(scanner);
    expect(
      (scannerRect.center.dy - greetingRect.center.dy).abs(),
      lessThanOrEqualTo(1),
    );
  });

  testWidgets('records an expense end to end through the real UI', (
    tester,
  ) async {
    await pumpApp(tester);

    await openSection(tester, 'المالية');

    await tester.tap(find.text('حركة جديدة').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '150.50');
    await tester.tap(find.text('اختر التصنيف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طعام ومشروبات').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('تم حفظ المعاملة.'), findsOneWidget);
    // The screen prints money in Arabic-Indic digits.
    expect(find.textContaining('150.50'), findsWidgets);
  });

  testWidgets('shows the amount-entry hint in Latin digits', (
    tester,
  ) async {
    await pumpApp(tester);
    await openSection(tester, 'المالية');
    await tester.tap(find.text('حركة جديدة').first);
    await tester.pumpAndSettle();

    final amount = tester.widget<TextField>(find.byType(TextField).first);
    expect(amount.decoration?.hintText, '0.00');
  });

  testWidgets('switches to the desktop shell on a wide window', (tester) async {
    await pumpApp(tester, size: const Size(1440, 900));

    expect(find.byType(AppSidebar), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(find.text('الرصيد'), findsOneWidget);
  });

  testWidgets('rejects an empty amount instead of saving nothing', (
    tester,
  ) async {
    await pumpApp(tester);
    await openSection(tester, 'المالية');
    await tester.tap(find.text('حركة جديدة').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('أدخل مبلغًا صحيحًا أكبر من صفر.'), findsOneWidget);
  });

  testWidgets('creates a note through the UI and keeps it', (tester) async {
    await pumpApp(tester);

    await openSection(tester, 'الملاحظات والمهام');

    await tester.tap(find.text('ملاحظة جديدة').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'خطة الأسبوع');
    // The body is the rich editor now, not a plain field. The platform input
    // cannot drive an empty Quill document from a test, so the line is written
    // the way the editor writes one: into its own document.
    final body = tester.widget<QuillEditor>(find.byType(QuillEditor)).controller;
    body.document.insert(0, 'مراجعة الميزانية يوم الأحد');
    await tester.pumpAndSettle();
    // The editor autosaves half a second after typing stops.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    expect(find.text('خطة الأسبوع'), findsWidgets);
  });

  testWidgets('creates and completes a task through the UI', (tester) async {
    await pumpApp(tester);

    await openSection(tester, 'المهام');

    await tester.tap(find.text('مهمة جديدة').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'مراجعة الحسابات');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('مراجعة الحسابات'), findsWidgets);

    // The round control on the row is the one that completes it.
    await tester.tap(find.byType(AppCheckCircle).first);
    await tester.pumpAndSettle();

    // A completed task leaves the open list.
    expect(find.text('مراجعة الحسابات'), findsNothing);
  });
}
