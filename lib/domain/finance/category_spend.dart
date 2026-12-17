import '../models/finance_extras.dart';
import '../models/txn.dart';

/// Where a month's spending went, by category.
///
/// A transaction that carries split lines is counted by its lines, not by its
/// own category: that is the whole point of splitting it. Everything else falls
/// back to its category. This is the only place that rule lives, so the budget
/// screen and the category chart cannot disagree.
class SpendBreakdown {
  const SpendBreakdown({
    required this.byCategory,
    required this.uncategorisedMinor,
    required this.totalMinor,
  });

  /// Category id to the minor units spent in it.
  final Map<String, int> byCategory;

  /// Spending on transactions that have no category and no split lines.
  final int uncategorisedMinor;

  /// Every expense of the set, split or not. The money that left the account,
  /// which is what an overall budget is measured against.
  final int totalMinor;
}

SpendBreakdown spendBreakdown(
  Iterable<Txn> transactions,
  Map<String, List<TxnSplit>> splitsByTxn,
) {
  final byCategory = <String, int>{};
  var uncategorised = 0;
  var total = 0;
  for (final txn in transactions) {
    if (txn.type != TxnType.expense) continue;
    total += txn.amountMinor;
    final splits = splitsByTxn[txn.id];
    if (splits != null && splits.isNotEmpty) {
      for (final split in splits) {
        byCategory[split.categoryId] =
            (byCategory[split.categoryId] ?? 0) + split.amountMinor;
      }
      continue;
    }
    final categoryId = txn.categoryId;
    if (categoryId == null) {
      uncategorised += txn.amountMinor;
      continue;
    }
    byCategory[categoryId] = (byCategory[categoryId] ?? 0) + txn.amountMinor;
  }
  return SpendBreakdown(
    byCategory: byCategory,
    uncategorisedMinor: uncategorised,
    totalMinor: total,
  );
}
