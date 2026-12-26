import '../models/txn.dart';

/// Income and expense for a set of transactions.
///
/// A transfer moves money between two of the user's own accounts, so it is
/// neither income nor expense. That rule lives here and only here: the
/// dashboard, the reports and the exported PDF all read their numbers from
/// [totalsOf], so they cannot drift apart.
class MonthTotals {
  const MonthTotals({required this.incomeMinor, required this.expenseMinor});

  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;
}

MonthTotals totalsOf(Iterable<Txn> transactions) {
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
}
