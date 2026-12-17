import 'package:drift/drift.dart';

import '../../core/format/dates.dart';
import '../../domain/models/txn.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../db/app_database.dart';

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Txn>> watchRecent({int limit = 20}) {
    final query = _db.select(_db.txnEntries)
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ])
      ..limit(limit);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Stream<List<Txn>> watchMonth(DateTime month) {
    final from = Dates.startOfMonth(month);
    final to = DateTime(month.year, month.month + 1);
    return _watchRange(from, to);
  }

  Stream<List<Txn>> _watchRange(DateTime from, DateTime to) {
    final query = _db.select(_db.txnEntries)
      ..where((t) => t.occurredAt.isBiggerOrEqualValue(from))
      ..where((t) => t.occurredAt.isSmallerThanValue(to))
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Stream<List<MonthlyTotals>> watchTrend({
    required DateTime endMonth,
    int months = 6,
  }) {
    final monthsList = Dates.lastMonths(endMonth, months);
    final from = monthsList.first;
    final to = DateTime(endMonth.year, endMonth.month + 1);
    return _watchRange(from, to).map((txns) {
      final income = <String, int>{};
      final expense = <String, int>{};
      for (final txn in txns) {
        final key = Dates.periodKey(txn.occurredAt);
        switch (txn.type) {
          case TxnType.income:
            income[key] = (income[key] ?? 0) + txn.amountMinor;
          case TxnType.expense:
            expense[key] = (expense[key] ?? 0) + txn.amountMinor;
          case TxnType.transfer:
            break;
        }
      }
      return monthsList
          .map(
            (month) => MonthlyTotals(
              periodKey: Dates.periodKey(month),
              incomeMinor: income[Dates.periodKey(month)] ?? 0,
              expenseMinor: expense[Dates.periodKey(month)] ?? 0,
            ),
          )
          .toList(growable: false);
    });
  }

  @override
  Stream<List<CategorySpend>> watchCategorySpend(DateTime month) {
    final from = Dates.startOfMonth(month);
    final to = DateTime(month.year, month.month + 1);
    final query =
        _db.select(_db.txnEntries).join([
            innerJoin(
              _db.categories,
              _db.categories.id.equalsExp(_db.txnEntries.categoryId),
            ),
          ])
          ..where(_db.txnEntries.type.equalsValue(TxnType.expense))
          ..where(_db.txnEntries.occurredAt.isBiggerOrEqualValue(from))
          ..where(_db.txnEntries.occurredAt.isSmallerThanValue(to));

    return query.watch().map((rows) {
      final totals = <String, int>{};
      final labels = <String, String>{};
      final colors = <String, String>{};
      for (final row in rows) {
        final txn = row.readTable(_db.txnEntries);
        final category = row.readTable(_db.categories);
        totals[category.id] = (totals[category.id] ?? 0) + txn.amountMinor;
        labels[category.id] = category.name;
        colors[category.id] = category.colorHex;
      }
      final result = totals.entries
          .map(
            (entry) => CategorySpend(
              categoryId: entry.key,
              label: labels[entry.key] ?? '',
              colorHex: colors[entry.key] ?? '#D9A441',
              totalMinor: entry.value,
            ),
          )
          .toList();
      result.sort((a, b) => b.totalMinor.compareTo(a.totalMinor));
      return result;
    });
  }

  @override
  Future<List<Txn>> listBetween(DateTime from, DateTime to) async {
    final query = _db.select(_db.txnEntries)
      ..where((t) => t.occurredAt.isBiggerOrEqualValue(from))
      ..where((t) => t.occurredAt.isSmallerThanValue(to))
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    final rows = await query.get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<Txn?> findById(String id) async {
    final row = await (_db.select(
      _db.txnEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(Txn txn) async {
    await _db
        .into(_db.txnEntries)
        .insertOnConflictUpdate(
          TxnEntriesCompanion.insert(
            id: txn.id,
            type: txn.type,
            amountMinor: txn.amountMinor,
            currency: txn.currency,
            occurredAt: txn.occurredAt,
            accountId: txn.accountId,
            createdAt: txn.createdAt,
            updatedAt: txn.updatedAt,
            categoryId: Value(txn.categoryId),
            transferAccountId: Value(txn.transferAccountId),
            payee: Value(txn.payee),
            note: Value(txn.note),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.txnEntries)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> deleteAll() async {
    await _db.delete(_db.txnEntries).go();
  }

  Txn _toDomain(TxnRow row) => Txn(
    id: row.id,
    type: row.type,
    amountMinor: row.amountMinor,
    currency: row.currency,
    occurredAt: row.occurredAt,
    accountId: row.accountId,
    categoryId: row.categoryId,
    transferAccountId: row.transferAccountId,
    payee: row.payee,
    note: row.note,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
