import 'package:drift/drift.dart';

import '../../core/format/dates.dart';
import '../../domain/models/finance_extras.dart';
import '../../domain/models/txn.dart';
import '../../domain/models/txn_attachment.dart';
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

  /// A transfer has to name a destination that is not its own source.
  void _checkTransfer(Txn txn) {
    if (txn.type != TxnType.transfer) return;
    final destination = txn.transferAccountId;
    if (destination == null || destination.isEmpty) {
      throw const InvalidTransferException('a transfer needs a destination');
    }
    if (destination == txn.accountId) {
      throw const InvalidTransferException(
        'a transfer cannot point at its own account',
      );
    }
  }

  @override
  Future<void> save(Txn txn) async {
    _checkTransfer(txn);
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
  Future<void> saveWithSplits(Txn txn, List<TxnSplit> splits) async {
    _checkTransfer(txn);
    await _db.transaction(() async {
      await save(txn);
      await (_db.delete(_db.txnSplits)..where((s) => s.txnId.equals(txn.id)))
          .go();
      for (final split in splits) {
        await _db
            .into(_db.txnSplits)
            .insert(
              TxnSplitsCompanion.insert(
                id: split.id,
                txnId: txn.id,
                categoryId: split.categoryId,
                amountMinor: split.amountMinor,
              ),
            );
      }
    });
  }

  @override
  @override
  Stream<List<TxnAttachment>> watchAttachments(String txnId) {
    final select = _db.select(_db.txnAttachments)
      ..where((t) => t.txnId.equals(txnId))
      ..orderBy([(t) => OrderingTerm.asc(t.addedAt)]);
    return select.watch().map(
      (rows) => rows
          .map(
            (row) => TxnAttachment(
              id: row.id,
              txnId: row.txnId,
              path: row.path,
              name: row.name,
              addedAt: row.addedAt,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<void> addAttachment(TxnAttachment attachment) async {
    await _db
        .into(_db.txnAttachments)
        .insertOnConflictUpdate(
          TxnAttachmentsCompanion.insert(
            id: attachment.id,
            txnId: attachment.txnId,
            path: attachment.path,
            name: Value(attachment.name),
            addedAt: attachment.addedAt,
          ),
        );
  }

  @override
  Future<void> removeAttachment(String id) async {
    await (_db.delete(_db.txnAttachments)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> delete(String id) async {
    // The split lines and the files reference the transaction, so they go
    // first, in the same transaction: a bare delete hit the foreign key and
    // failed silently.
    await _db.transaction(() async {
      await (_db.delete(_db.txnSplits)..where((s) => s.txnId.equals(id))).go();
      await (_db.delete(_db.txnAttachments)..where((a) => a.txnId.equals(id)))
          .go();
      await (_db.delete(_db.txnEntries)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Future<void> deleteAll() async {
    await _db.transaction(() async {
      await _db.delete(_db.txnSplits).go();
      await _db.delete(_db.txnEntries).go();
    });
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
