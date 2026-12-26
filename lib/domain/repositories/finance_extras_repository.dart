import '../models/finance_extras.dart';

/// Debts, savings goals, recurring rules and transaction splits. Net worth is
/// worked out from what these return, in computeNetWorth().
abstract class FinanceExtrasRepository {
  Stream<List<Debt>> watchDebts();

  Future<void> saveDebt(Debt debt);

  Future<void> deleteDebt(String id);

  Future<void> setDebtSettled(String id, bool settled);

  Stream<List<SavingsGoal>> watchGoals();

  Future<void> saveGoal(SavingsGoal goal);

  Future<void> deleteGoal(String id);

  Future<void> addToGoal(String id, int amountMinor);

  Stream<List<RecurringRule>> watchRecurring();

  Future<void> saveRecurring(RecurringRule rule);

  Future<void> deleteRecurring(String id);

  Future<void> setRecurringActive(String id, bool active);

  /// Records every active rule that is due at or before [now] and moves it on.
  /// Returns how many transactions were created.
  Future<int> runDueRecurring(DateTime now);

  Future<List<TxnSplit>> splitsFor(String txnId);

  /// Every split line in the database, newest transactions included, so a
  /// screen can allocate a month's spending without a query per transaction.
  Stream<List<TxnSplit>> watchSplits();

  /// Replaces the split of a transaction. The parts must add up to the total.
  Future<void> saveSplits(String txnId, List<TxnSplit> splits);


}
