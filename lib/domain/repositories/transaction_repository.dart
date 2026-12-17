import '../models/txn.dart';

abstract class TransactionRepository {
  Stream<List<Txn>> watchRecent({int limit = 20});

  /// Every transaction inside the calendar month of [month].
  Stream<List<Txn>> watchMonth(DateTime month);

  /// Income and expense totals per month for the trend chart. Transfers are
  /// never included.
  Stream<List<MonthlyTotals>> watchTrend({
    required DateTime endMonth,
    int months = 6,
  });

  /// Expense totals per category for the month of [month].
  Stream<List<CategorySpend>> watchCategorySpend(DateTime month);

  Future<List<Txn>> listBetween(DateTime from, DateTime to);

  Future<Txn?> findById(String id);

  Future<void> save(Txn txn);

  Future<void> delete(String id);

  Future<void> deleteAll();
}
