import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/finance_extras.dart';
import '../../domain/models/txn.dart';
import '../../domain/repositories/finance_extras_repository.dart';
import '../db/app_database.dart';

/// How many entries one rule may write in a single run. A rule whose date is
/// far in the past is caught up to now and then continues normally.
const int _maxOccurrencesPerRun = 500;

class DriftFinanceExtrasRepository implements FinanceExtrasRepository {
  DriftFinanceExtrasRepository(this._db);

  final AppDatabase _db;

  Debt _debt(DebtRow row) => Debt(
    id: row.id,
    name: row.name,
    counterparty: row.counterparty,
    amountMinor: row.amountMinor,
    currency: row.currency,
    direction: row.direction == 'owedToMe'
        ? DebtDirection.owedToMe
        : DebtDirection.owedByMe,
    dueDate: row.dueDate,
    settled: row.settled,
    note: row.note,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  SavingsGoal _goal(SavingsGoalRow row) => SavingsGoal(
    id: row.id,
    name: row.name,
    targetMinor: row.targetMinor,
    savedMinor: row.savedMinor,
    currency: row.currency,
    targetDate: row.targetDate,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  RecurringRule _rule(RecurringRuleRow row) => RecurringRule(
    id: row.id,
    type: row.type.name,
    amountMinor: row.amountMinor,
    currency: row.currency,
    accountId: row.accountId,
    categoryId: row.categoryId,
    payee: row.payee,
    frequency: RecurrenceFrequency.values.firstWhere(
      (value) => value.name == row.frequency,
      orElse: () => RecurrenceFrequency.monthly,
    ),
    nextRunAt: row.nextRunAt,
    dueDay: row.dueDay,
    active: row.active,
    createdAt: row.createdAt,
  );

  @override
  Stream<List<Debt>> watchDebts() {
    final query = _db.select(_db.debts)
      ..orderBy([
        (t) => OrderingTerm.asc(t.settled),
        (t) => OrderingTerm.asc(t.dueDate),
      ]);
    return query.watch().map((rows) => rows.map(_debt).toList());
  }

  @override
  Future<void> saveDebt(Debt debt) async {
    await _db
        .into(_db.debts)
        .insertOnConflictUpdate(
          DebtsCompanion.insert(
            id: debt.id,
            name: debt.name,
            counterparty: Value(debt.counterparty),
            amountMinor: debt.amountMinor,
            currency: debt.currency,
            direction: debt.direction.name,
            dueDate: Value(debt.dueDate),
            settled: Value(debt.settled),
            note: Value(debt.note),
            createdAt: debt.createdAt,
            updatedAt: debt.updatedAt,
          ),
        );
  }

  @override
  Future<void> deleteDebt(String id) async {
    await (_db.delete(_db.debts)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setDebtSettled(String id, bool settled) async {
    await (_db.update(_db.debts)..where((t) => t.id.equals(id))).write(
      DebtsCompanion(settled: Value(settled), updatedAt: Value(DateTime.now())),
    );
  }

  @override
  Stream<List<SavingsGoal>> watchGoals() {
    final query = _db.select(_db.savingsGoals)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(_goal).toList());
  }

  @override
  Future<void> saveGoal(SavingsGoal goal) async {
    await _db
        .into(_db.savingsGoals)
        .insertOnConflictUpdate(
          SavingsGoalsCompanion.insert(
            id: goal.id,
            name: goal.name,
            targetMinor: goal.targetMinor,
            savedMinor: Value(goal.savedMinor),
            currency: goal.currency,
            targetDate: Value(goal.targetDate),
            createdAt: goal.createdAt,
            updatedAt: goal.updatedAt,
          ),
        );
  }

  @override
  Future<void> deleteGoal(String id) async {
    await (_db.delete(_db.savingsGoals)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> addToGoal(String id, int amountMinor) async {
    final row = await (_db.select(
      _db.savingsGoals,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final next = (row.savedMinor + amountMinor).clamp(0, 1 << 62);
    await (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
      SavingsGoalsCompanion(
        savedMinor: Value(next),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Stream<List<RecurringRule>> watchRecurring() {
    final query = _db.select(_db.recurringRules)
      ..orderBy([(t) => OrderingTerm.asc(t.nextRunAt)]);
    return query.watch().map((rows) => rows.map(_rule).toList());
  }

  @override
  Future<void> saveRecurring(RecurringRule rule) async {
    await _db
        .into(_db.recurringRules)
        .insertOnConflictUpdate(
          RecurringRulesCompanion.insert(
            id: rule.id,
            type: TxnType.values.firstWhere(
              (value) => value.name == rule.type,
              orElse: () => TxnType.expense,
            ),
            amountMinor: rule.amountMinor,
            currency: rule.currency,
            accountId: rule.accountId,
            categoryId: Value(rule.categoryId),
            payee: Value(rule.payee),
            frequency: rule.frequency.name,
            nextRunAt: rule.nextRunAt,
            dueDay: Value(rule.dueDay),
            active: Value(rule.active),
            createdAt: rule.createdAt,
          ),
        );
  }

  @override
  Future<void> deleteRecurring(String id) async {
    await (_db.delete(_db.recurringRules)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setRecurringActive(String id, bool active) async {
    await (_db.update(_db.recurringRules)..where((t) => t.id.equals(id))).write(
      RecurringRulesCompanion(active: Value(active)),
    );
  }

  @override
  Future<int> runDueRecurring(DateTime now) async {
    final due =
        await (_db.select(_db.recurringRules)..where(
              (t) =>
                  t.active.equals(true) &
                  t.nextRunAt.isSmallerOrEqualValue(now),
            ))
            .get();
    var created = 0;
    // The rows and the rule's next date move together: two writes let a kill
    // land between them and duplicate the same month on the next launch.
    await _db.transaction(() async {
      for (final rule in due) {
        var next = rule.nextRunAt;
        var made = 0;
        while (!next.isAfter(now)) {
          if (made >= _maxOccurrencesPerRun) {
            // The cap is a safety net, not a stopping point: leaving the date
            // in the past made the next launch write another 500 rows, and the
            // one after that another 500.
            while (!next.isAfter(now)) {
              next = _rule(rule).nextAfter(next);
            }
            break;
          }
          await _db
              .into(_db.txnEntries)
              .insert(
                TxnEntriesCompanion.insert(
                  id: const Uuid().v4(),
                  type: rule.type,
                  amountMinor: rule.amountMinor,
                  currency: rule.currency,
                  occurredAt: next,
                  accountId: rule.accountId,
                  categoryId: Value(rule.categoryId),
                  payee: Value(rule.payee),
                  note: const Value('متكرر'),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ),
              );
          created++;
          made++;
          next = _rule(rule).nextAfter(next);
        }
        await (_db.update(_db.recurringRules)
              ..where((t) => t.id.equals(rule.id)))
            .write(RecurringRulesCompanion(nextRunAt: Value(next)));
      }
    });
    return created;
  }

  @override
  Stream<List<TxnSplit>> watchSplits() {
    final query = _db.select(_db.txnSplits);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => TxnSplit(
              id: row.id,
              txnId: row.txnId,
              categoryId: row.categoryId,
              amountMinor: row.amountMinor,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<List<TxnSplit>> splitsFor(String txnId) async {
    final rows = await (_db.select(
      _db.txnSplits,
    )..where((t) => t.txnId.equals(txnId))).get();
    return rows
        .map(
          (row) => TxnSplit(
            id: row.id,
            txnId: row.txnId,
            categoryId: row.categoryId,
            amountMinor: row.amountMinor,
          ),
        )
        .toList();
  }

  @override
  Future<void> saveSplits(String txnId, List<TxnSplit> splits) async {
    await _db.transaction(() async {
      await (_db.delete(
        _db.txnSplits,
      )..where((t) => t.txnId.equals(txnId))).go();
      for (final split in splits) {
        await _db
            .into(_db.txnSplits)
            .insert(
              TxnSplitsCompanion.insert(
                id: split.id,
                txnId: txnId,
                categoryId: split.categoryId,
                amountMinor: split.amountMinor,
              ),
            );
      }
    });
  }

  @override
  Future<NetWorth> netWorth() async {
    final balances = await _db.select(_db.accounts).get();
    final movements = await _db.select(_db.txnEntries).get();
    final debts = await _db.select(_db.debts).get();
    final goals = await _db.select(_db.savingsGoals).get();

    var assets = 0;
    for (final account in balances) {
      if (account.archived) continue;
      var balance = account.openingBalanceMinor;
      for (final txn in movements) {
        if (txn.accountId == account.id) {
          balance += txn.type == TxnType.income
              ? txn.amountMinor
              : -txn.amountMinor;
        }
        if (txn.transferAccountId == account.id) {
          balance += txn.amountMinor;
        }
      }
      assets += balance;
    }
    var liabilities = 0;
    for (final debt in debts.where((row) => !row.settled)) {
      if (debt.direction == DebtDirection.owedByMe.name) {
        liabilities += debt.amountMinor;
      } else {
        assets += debt.amountMinor;
      }
    }
    final savings = goals.fold<int>(0, (sum, goal) => sum + goal.savedMinor);
    return NetWorth(
      assetsMinor: assets,
      liabilitiesMinor: liabilities,
      savingsMinor: savings,
    );
  }

}
