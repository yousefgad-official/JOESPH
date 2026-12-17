import 'finance/category_spend.dart';
import 'models/budget.dart';
import 'models/category.dart';
import 'models/finance_extras.dart';
import 'models/txn.dart';

/// Pure budget arithmetic, kept out of the widgets so it can be tested on its
/// own. Spending is measured from the transactions passed in, which must be the
/// transactions of the same month as the budgets.
class BudgetEngine {
  const BudgetEngine._();

  static List<BudgetProgress> progress({
    required List<Budget> budgets,
    required List<Txn> monthTransactions,
    required Map<String, Category> categoriesById,
    Map<String, List<TxnSplit>> splitsByTxn = const {},
  }) {
    // One rule for what a category spent: a split transaction charges each of
    // its lines, not its own category. See [spendBreakdown].
    final spend = spendBreakdown(monthTransactions, splitsByTxn);
    final totalSpent = spend.totalMinor;
    final spentByCategory = spend.byCategory;

    final result = budgets.map((budget) {
      final categoryId = budget.categoryId;
      final spent = categoryId == null
          ? totalSpent
          : (spentByCategory[categoryId] ?? 0);
      final category = categoryId == null ? null : categoriesById[categoryId];
      return BudgetProgress(
        budget: budget,
        spentMinor: spent,
        categoryLabel: category?.name,
        categoryColorHex: category?.colorHex,
      );
    }).toList();

    result.sort((a, b) {
      if (a.budget.isOverall != b.budget.isOverall) {
        return a.budget.isOverall ? -1 : 1;
      }
      return b.percent.compareTo(a.percent);
    });
    return result;
  }

  /// The highest alert reached across all budgets, or
  /// [BudgetAlertLevel.none] when everything is comfortable.
  static BudgetAlertLevel worstLevel(List<BudgetProgress> progress) {
    var worst = BudgetAlertLevel.none;
    for (final item in progress) {
      if (item.level.index > worst.index) worst = item.level;
    }
    return worst;
  }
}
