import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/finance_extras.dart';
import 'package:joesph/features/finance/extras_tabs.dart';
import 'package:material_ui/material_ui.dart';

/// A debt, a goal and a recurring rule each used to be deleted by one tap on
/// an × icon, with no question and no way back. These tests hold the two
/// halves that matter: cancel keeps the row, confirm removes it.
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 19, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    await DriftAccountRepository(db).save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        currency: 'EGP',
        openingBalanceMinor: 500000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final extras = DriftFinanceExtrasRepository(db);
    await extras.saveDebt(
      Debt(
        id: 'd1',
        name: 'قرض العربية',
        amountMinor: 4500000,
        currency: 'EGP',
        direction: DebtDirection.owedByMe,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await extras.saveGoal(
      SavingsGoal(
        id: 'g1',
        name: 'لابتوب جديد',
        targetMinor: 6000000,
        savedMinor: 1250000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await extras.saveRecurring(
      RecurringRule(
        id: 'r1',
        type: 'expense',
        amountMinor: 15000,
        currency: 'EGP',
        accountId: 'acc-1',
        payee: 'الإنترنت',
        frequency: RecurrenceFrequency.monthly,
        nextRunAt: DateTime(2027, 1, 1),
        createdAt: now,
      ),
    );
  });

  tearDown(() async => db.close());

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todayProvider.overrideWithValue(now),
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<int> debts() async => (await db.select(db.debts).get()).length;
  Future<int> goals() async => (await db.select(db.savingsGoals).get()).length;
  Future<int> rules() async => (await db.select(db.recurringRules).get()).length;

  testWidgets('a debt is not deleted until the question is answered', (
    tester,
  ) async {
    await pump(tester, const DebtsTab());
    expect(await debts(), 1);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.textContaining('قرض العربية'),
      findsWidgets,
      reason: 'the question names the debt instead of asking "are you sure"',
    );

    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(await debts(), 1, reason: 'cancelling keeps the debt');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await debts(), 0, reason: 'answering yes deletes it');
  });

  testWidgets('a goal is not deleted until the question is answered', (
    tester,
  ) async {
    await pump(tester, const GoalsTab());
    expect(await goals(), 1);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('لابتوب جديد'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(await goals(), 1);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await goals(), 0);
  });

  testWidgets('a recurring rule is not deleted until the question is answered', (
    tester,
  ) async {
    await pump(tester, const RecurringTab());
    expect(await rules(), 1);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('الإنترنت'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(await rules(), 1);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await rules(), 0);
  });
}
