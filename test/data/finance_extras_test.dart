import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/domain/models/finance_extras.dart';

void main() {
  late AppDatabase db;
  late DriftFinanceExtrasRepository repository;
  final now = DateTime(2026, 12, 17, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftFinanceExtrasRepository(db);
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-1',
            name: 'المحفظة',
            type: AccountType.cash,
            openingBalanceMinor: const Value(100000),
            currency: 'EGP',
            createdAt: now,
            updatedAt: now,
          ),
        );
  });

  tearDown(() => db.close());

  test('a debt is stored with its direction and can be settled', () async {
    await repository.saveDebt(
      Debt(
        id: 'd1',
        name: 'قرض من أحمد',
        amountMinor: 50000,
        currency: 'EGP',
        direction: DebtDirection.owedByMe,
        createdAt: now,
        updatedAt: now,
      ),
    );

    var debts = await repository.watchDebts().first;
    expect(debts.single.iOwe, isTrue);

    await repository.setDebtSettled('d1', true);
    debts = await repository.watchDebts().first;
    expect(debts.single.settled, isTrue);
  });

  test('a savings goal keeps a running total and its progress', () async {
    await repository.saveGoal(
      SavingsGoal(
        id: 'g1',
        name: 'عمرة',
        targetMinor: 300000,
        savedMinor: 0,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await repository.addToGoal('g1', 50000);
    await repository.addToGoal('g1', 25000);

    final goal = (await repository.watchGoals().first).single;
    expect(goal.savedMinor, 75000);
    expect(goal.progress, closeTo(0.25, 0.001));
    expect(goal.remaining, 225000);
    expect(goal.reached, isFalse);
  });

  test('a due recurring rule writes its transactions and moves on', () async {
    await repository.saveRecurring(
      RecurringRule(
        id: 'r1',
        type: 'expense',
        amountMinor: 15000,
        currency: 'EGP',
        accountId: 'acc-1',
        payee: 'الإنترنت',
        frequency: RecurrenceFrequency.monthly,
        nextRunAt: DateTime(2026, 10, 1),
        createdAt: now,
      ),
    );

    final created = await repository.runDueRecurring(now);
    expect(created, 3); // October, November, December

    final rules = await repository.watchRecurring().first;
    expect(rules.single.nextRunAt, DateTime(2027, 1, 1));

    final rows = await db.select(db.txnEntries).get();
    expect(rows, hasLength(3));
    expect(rows.every((row) => row.payee == 'الإنترنت'), isTrue);

    // Running again the same day must not duplicate anything.
    expect(await repository.runDueRecurring(now), 0);
    expect(await db.select(db.txnEntries).get(), hasLength(3));
  });

  test('a rule set on the 31st stays in its own month', () async {
    // 31 January plus one month is 3 March if the date is normalised blindly.
    final rule = RecurringRule(
      id: 'r2',
      type: 'expense',
      amountMinor: 1000,
      currency: 'EGP',
      accountId: 'acc-1',
      frequency: RecurrenceFrequency.monthly,
      nextRunAt: DateTime(2026, 1, 31),
      createdAt: now,
    );
    expect(rule.nextAfter(DateTime(2026, 1, 31)), DateTime(2026, 2, 28));
    expect(rule.nextAfter(DateTime(2026, 3, 31)), DateTime(2026, 4, 30));

    final yearly = RecurringRule(
      id: 'r3',
      type: 'expense',
      amountMinor: 1000,
      currency: 'EGP',
      accountId: 'acc-1',
      frequency: RecurrenceFrequency.yearly,
      nextRunAt: DateTime(2024, 2, 29),
      createdAt: now,
    );
    expect(yearly.nextAfter(DateTime(2024, 2, 29)), DateTime(2025, 2, 28));
  });

  test('a split is stored and replaced, not appended', () async {
    // A split belongs to a real transaction, and the database enforces that.
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c1',
            name: 'طعام',
            kind: CategoryKind.expense,
            createdAt: now,
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c2',
            name: 'مواصلات',
            kind: CategoryKind.expense,
            createdAt: now,
          ),
        );
    await db
        .into(db.txnEntries)
        .insert(
          TxnEntriesCompanion.insert(
            id: 't1',
            type: TxnType.expense,
            amountMinor: 10000,
            currency: 'EGP',
            occurredAt: now,
            accountId: 'acc-1',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await repository.saveSplits('t1', [
      const TxnSplit(id: 's1', txnId: 't1', categoryId: 'c1', amountMinor: 6000),
      const TxnSplit(id: 's2', txnId: 't1', categoryId: 'c2', amountMinor: 4000),
    ]);
    expect(await repository.splitsFor('t1'), hasLength(2));

    await repository.saveSplits('t1', [
      const TxnSplit(
        id: 's3',
        txnId: 't1',
        categoryId: 'c1',
        amountMinor: 10000,
      ),
    ]);
    final splits = await repository.splitsFor('t1');
    expect(splits, hasLength(1));
    expect(splits.single.amountMinor, 10000);
  });

  test(
    'net worth adds savings and what is owed to the user, and subtracts debts',
    () async {
      await repository.saveGoal(
        SavingsGoal(
          id: 'g1',
          name: 'طوارئ',
          targetMinor: 100000,
          savedMinor: 40000,
          currency: 'EGP',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repository.saveDebt(
        Debt(
          id: 'd1',
          name: 'عليّ',
          amountMinor: 30000,
          currency: 'EGP',
          direction: DebtDirection.owedByMe,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repository.saveDebt(
        Debt(
          id: 'd2',
          name: 'لي عند سامي',
          amountMinor: 20000,
          currency: 'EGP',
          direction: DebtDirection.owedToMe,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final worth = computeNetWorth(
        balances: await DriftAccountRepository(db).watchBalances().first,
        debts: await repository.watchDebts().first,
        goals: await repository.watchGoals().first,
      );
      // The accounts line holds what the accounts hold, nothing else.
      expect(worth.assetsMinor, 100000);
      expect(worth.owedToMeMinor, 20000);
      expect(worth.savingsMinor, 40000);
      expect(worth.liabilitiesMinor, 30000);
      expect(worth.totalMinor, 100000 + 20000 + 40000 - 30000);
      // The lines on the card add up to the number printed above them.
      expect(
        worth.assetsMinor +
            worth.owedToMeMinor +
            worth.savingsMinor -
            worth.liabilitiesMinor,
        worth.totalMinor,
      );
    },
  );
}
