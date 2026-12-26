import '../models/budget.dart';

abstract class BudgetRepository {
  Stream<List<Budget>> watchPeriod(String periodKey);

  Future<List<Budget>> getPeriod(String periodKey);

  Future<Budget?> findById(String id);

  Future<void> save(Budget budget);

  Future<void> delete(String id);
}
