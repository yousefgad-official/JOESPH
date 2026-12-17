import 'package:drift/drift.dart';

import '../../domain/models/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../db/app_database.dart';

class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Budget>> watchPeriod(String periodKey) {
    final query = _db.select(_db.budgets)
      ..where((t) => t.periodKey.equals(periodKey))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<List<Budget>> getPeriod(String periodKey) async {
    final query = _db.select(_db.budgets)
      ..where((t) => t.periodKey.equals(periodKey))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<Budget?> findById(String id) async {
    final row = await (_db.select(
      _db.budgets,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(Budget budget) async {
    await _db
        .into(_db.budgets)
        .insertOnConflictUpdate(
          BudgetsCompanion.insert(
            id: budget.id,
            periodKey: budget.periodKey,
            limitMinor: budget.limitMinor,
            currency: budget.currency,
            createdAt: budget.createdAt,
            updatedAt: budget.updatedAt,
            categoryId: Value(budget.categoryId),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.budgets)..where((t) => t.id.equals(id))).go();
  }

  Budget _toDomain(BudgetRow row) => Budget(
    id: row.id,
    periodKey: row.periodKey,
    categoryId: row.categoryId,
    limitMinor: row.limitMinor,
    currency: row.currency,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
