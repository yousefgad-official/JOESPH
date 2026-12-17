import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_budget_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/finance/category_spend.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository transactions;
  late DriftBudgetRepository budgets;
  late DriftSettingsRepository settings;

  final createdAt = DateTime(2026, 12, 1, 9);

  Account account(String id, String name, int opening) => Account(
    id: id,
    name: name,
    type: AccountType.cash,
    openingBalanceMinor: opening,
    currency: 'EGP',
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  Txn txn({
    required String id,
    required TxnType type,
    required int amountMinor,
    required String accountId,
    String? categoryId,
    String? transferAccountId,
    DateTime? at,
  }) => Txn(
    id: id,
    type: type,
    amountMinor: amountMinor,
    currency: 'EGP',
    occurredAt: at ?? DateTime(2026, 12, 10, 12),
    accountId: accountId,
    categoryId: categoryId,
    transferAccountId: transferAccountId,
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    accounts = DriftAccountRepository(db);
    categories = DriftCategoryRepository(db);
    transactions = DriftTransactionRepository(db);
    budgets = DriftBudgetRepository(db);
    settings = DriftSettingsRepository(db);
    await accounts.save(account('cash', 'نقدي', 100000));
    await accounts.save(account('bank', 'بنكي', 500000));
    await categories.ensureDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  test('starter categories are seeded once, in both directions', () async {
    final expense = await categories.getCategories(kind: CategoryKind.expense);
    final income = await categories.getCategories(kind: CategoryKind.income);
    expect(expense.length, greaterThanOrEqualTo(5));
    expect(income.length, greaterThanOrEqualTo(2));

    await categories.ensureDefaults();
    final again = await categories.getCategories(includeArchived: true);
    expect(again.length, expense.length + income.length);
  });

  test('balances follow income, expense and transfers', () async {
    await transactions.save(
      txn(id: 't1', type: TxnType.income, amountMinor: 250000, accountId: 'cash'),
    );
    await transactions.save(
      txn(id: 't2', type: TxnType.expense, amountMinor: 45000, accountId: 'cash'),
    );
    await transactions.save(
      txn(
        id: 't3',
        type: TxnType.transfer,
        amountMinor: 100000,
        accountId: 'cash',
        transferAccountId: 'bank',
      ),
    );

    final balances = await accounts.watchBalances().first;
    final byId = {
      for (final item in balances) item.account.id: item.balanceMinor,
    };

    // 1000.00 opening + 2500.00 income - 450.00 expense - 1000.00 transfer
    expect(byId['cash'], 100000 + 250000 - 45000 - 100000);
    // 5000.00 opening + 1000.00 received
    expect(byId['bank'], 500000 + 100000);
  });

  test('month totals exclude transfers', () async {
    await transactions.save(
      txn(id: 't1', type: TxnType.income, amountMinor: 800000, accountId: 'cash'),
    );
    await transactions.save(
      txn(id: 't2', type: TxnType.expense, amountMinor: 120000, accountId: 'cash'),
    );
    await transactions.save(
      txn(
        id: 't3',
        type: TxnType.transfer,
        amountMinor: 300000,
        accountId: 'cash',
        transferAccountId: 'bank',
      ),
    );

    final month = await transactions.watchMonth(DateTime(2026, 12)).first;
    var income = 0;
    var expense = 0;
    for (final item in month) {
      if (item.type == TxnType.income) income += item.amountMinor;
      if (item.type == TxnType.expense) expense += item.amountMinor;
    }
    expect(income, 800000);
    expect(expense, 120000);
    expect(month.length, 3);
  });

  test('transactions outside the month are not included', () async {
    await transactions.save(
      txn(
        id: 'old',
        type: TxnType.expense,
        amountMinor: 5000,
        accountId: 'cash',
        at: DateTime(2026, 11, 30, 23, 30),
      ),
    );
    await transactions.save(
      txn(id: 'new', type: TxnType.expense, amountMinor: 7000, accountId: 'cash'),
    );

    final december = await transactions.watchMonth(DateTime(2026, 12)).first;
    expect(december.map((e) => e.id), ['new']);
  });

  test('trend returns one entry per month, transfers ignored', () async {
    await transactions.save(
      txn(id: 't1', type: TxnType.expense, amountMinor: 20000, accountId: 'cash'),
    );
    await transactions.save(
      txn(
        id: 't2',
        type: TxnType.transfer,
        amountMinor: 90000,
        accountId: 'cash',
        transferAccountId: 'bank',
      ),
    );

    final trend = await transactions
        .watchTrend(endMonth: DateTime(2026, 12), months: 6)
        .first;
    expect(trend.length, 6);
    expect(trend.last.periodKey, '2026-12');
    expect(trend.last.expenseMinor, 20000);
    expect(trend.last.incomeMinor, 0);
  });

  test('a month read back is attributed to its category', () async {
    final food = (await categories.getCategories(kind: CategoryKind.expense))
        .firstWhere((category) => category.name == 'طعام ومشروبات');
    await transactions.save(
      txn(
        id: 't1',
        type: TxnType.expense,
        amountMinor: 35000,
        accountId: 'cash',
        categoryId: food.id,
      ),
    );

    final rows = await transactions.listBetween(
      DateTime(2026, 12),
      DateTime(2027),
    );
    final breakdown = spendBreakdown(rows, const {});
    expect(breakdown.byCategory[food.id], 35000);
    expect(food.name, 'طعام ومشروبات');
  });

  test('budgets are scoped to their period', () async {
    await budgets.save(
      Budget(
        id: 'b1',
        periodKey: '2026-12',
        limitMinor: 300000,
        currency: 'EGP',
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    );
    await budgets.save(
      Budget(
        id: 'b2',
        periodKey: '2027-01',
        limitMinor: 400000,
        currency: 'EGP',
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    );

    final december = await budgets.getPeriod('2026-12');
    expect(december.map((budget) => budget.id), ['b1']);
    expect(december.single.isOverall, isTrue);
  });

  test('deleting a transaction removes it from the ledger', () async {
    await transactions.save(
      txn(id: 't1', type: TxnType.expense, amountMinor: 1000, accountId: 'cash'),
    );
    expect(await transactions.listBetween(
      DateTime(2026, 12),
      DateTime(2027, 1),
    ), hasLength(1));

    await transactions.delete('t1');
    expect(
      await transactions.listBetween(DateTime(2026, 12), DateTime(2027, 1)),
      isEmpty,
    );
  });

  test('settings round-trip through the database', () async {
    expect((await settings.read()).languageCode, 'ar');

    await settings.write(
      const AppSettings(
        languageCode: 'en',
        themeMode: ThemeMode.light,
        currency: 'USD',
      ),
    );

    final stored = await settings.read();
    expect(stored.languageCode, 'en');
    expect(stored.themeMode, ThemeMode.light);
    expect(stored.currency, 'USD');
  });

  test('deleteAllData clears records and keeps settings', () async {
    await transactions.save(
      txn(id: 't1', type: TxnType.expense, amountMinor: 1000, accountId: 'cash'),
    );
    await settings.write(const AppSettings(languageCode: 'en'));

    await settings.deleteAllData();

    expect(await accounts.getAccounts(includeArchived: true), isEmpty);
    expect(
      await transactions.listBetween(DateTime(2026, 12), DateTime(2027, 1)),
      isEmpty,
    );
    expect((await settings.read()).languageCode, 'en');
  });
}
