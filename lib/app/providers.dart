import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format/dates.dart';
import '../data/db/app_database.dart';
import '../data/repositories/drift_account_repository.dart';
import '../data/repositories/drift_budget_repository.dart';
import '../data/repositories/drift_category_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../data/repositories/drift_transaction_repository.dart';
import '../domain/budget_engine.dart';
import '../domain/models/account.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/budget.dart';
import '../domain/models/category.dart';
import '../domain/models/txn.dart';
import '../domain/repositories/account_repository.dart';
import '../domain/repositories/budget_repository.dart';
import '../domain/repositories/category_repository.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/repositories/transaction_repository.dart';

/// The local database. Overridden in tests with an in-memory database.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.file();
  ref.onDispose(db.close);
  return db;
});

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => DriftAccountRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => DriftTransactionRepository(ref.watch(databaseProvider)),
);

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => DriftBudgetRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final settingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// Overridden in tests so dates are deterministic.
final todayProvider = Provider<DateTime>((ref) => DateTime.now());

final monthProvider = Provider<DateTime>(
  (ref) => Dates.startOfMonth(ref.watch(todayProvider)),
);

final currentPeriodKeyProvider = Provider<String>(
  (ref) => Dates.periodKey(ref.watch(monthProvider)),
);

final currencyProvider = Provider<String>(
  (ref) => ref.watch(settingsProvider).value?.currency ?? 'EGP',
);

final accountBalancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountRepositoryProvider).watchBalances(),
);

final accountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAccounts(),
);

final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchCategories(),
);

final categoriesByIdProvider = Provider<Map<String, Category>>((ref) {
  final list = ref.watch(categoriesProvider).value ?? const <Category>[];
  return {for (final category in list) category.id: category};
});

final monthTransactionsProvider = StreamProvider<List<Txn>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchMonth(ref.watch(monthProvider)),
);

/// Transactions of any month, keyed by period ("2026-12"), for the month
/// stepper in the transactions tab.
final monthTransactionsByPeriodProvider =
    StreamProvider.family<List<Txn>, String>((ref, periodKey) {
      final month = Dates.parsePeriodKey(periodKey) ?? DateTime.now();
      return ref.watch(transactionRepositoryProvider).watchMonth(month);
    });

final recentTransactionsProvider = StreamProvider<List<Txn>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchRecent(limit: 6),
);

final trendProvider = StreamProvider<List<MonthlyTotals>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchTrend(endMonth: ref.watch(monthProvider)),
);

final categorySpendProvider = StreamProvider<List<CategorySpend>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchCategorySpend(ref.watch(monthProvider)),
);

final budgetsProvider = StreamProvider<List<Budget>>(
  (ref) => ref
      .watch(budgetRepositoryProvider)
      .watchPeriod(ref.watch(currentPeriodKeyProvider)),
);

final budgetProgressProvider = Provider<List<BudgetProgress>>((ref) {
  final budgets = ref.watch(budgetsProvider).value ?? const <Budget>[];
  final transactions =
      ref.watch(monthTransactionsProvider).value ?? const <Txn>[];
  return BudgetEngine.progress(
    budgets: budgets,
    monthTransactions: transactions,
    categoriesById: ref.watch(categoriesByIdProvider),
  );
});

/// Income and expense for the current month, transfers excluded.
final monthTotalsProvider = Provider<MonthTotals>((ref) {
  final transactions =
      ref.watch(monthTransactionsProvider).value ?? const <Txn>[];
  var income = 0;
  var expense = 0;
  for (final txn in transactions) {
    switch (txn.type) {
      case TxnType.income:
        income += txn.amountMinor;
      case TxnType.expense:
        expense += txn.amountMinor;
      case TxnType.transfer:
        break;
    }
  }
  return MonthTotals(incomeMinor: income, expenseMinor: expense);
});

final totalBalanceProvider = Provider<int>((ref) {
  final balances =
      ref.watch(accountBalancesProvider).value ?? const <AccountBalance>[];
  return balances.fold<int>(0, (sum, item) => sum + item.balanceMinor);
});

final overallBudgetProvider = Provider<BudgetProgress?>((ref) {
  for (final item in ref.watch(budgetProgressProvider)) {
    if (item.budget.isOverall) return item;
  }
  return null;
});

/// How long the splash screen holds before the shell appears.
final splashDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 1100),
);

class MonthTotals {
  const MonthTotals({required this.incomeMinor, required this.expenseMinor});

  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;
}
