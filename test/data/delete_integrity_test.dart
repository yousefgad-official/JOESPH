import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/finance_extras.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/domain/repositories/account_repository.dart';
import 'package:joesph/domain/repositories/transaction_repository.dart';

/// Deletes that used to fail silently, and now either work or say why.
void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository transactions;
  late DriftFinanceExtrasRepository extras;

  final at = DateTime(2026, 12, 1, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    accounts = DriftAccountRepository(db);
    transactions = DriftTransactionRepository(db);
    extras = DriftFinanceExtrasRepository(db);
    await DriftCategoryRepository(db).ensureDefaults();
    await accounts.save(
      Account(
        id: 'acc-1',
        name: 'المحفظة',
        type: AccountType.cash,
        openingBalanceMinor: 0,
        currency: 'EGP',
        createdAt: at,
        updatedAt: at,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Txn expense({String id = 'txn-1'}) => Txn(
    id: id,
    type: TxnType.expense,
    amountMinor: 30000,
    currency: 'EGP',
    occurredAt: at,
    accountId: 'acc-1',
    createdAt: at,
    updatedAt: at,
  );

  test('an account with movements is refused, and nothing is deleted', () async {
    await transactions.save(expense());

    await expectLater(
      accounts.delete('acc-1'),
      throwsA(isA<AccountInUseException>()),
    );
    expect(await accounts.getAccounts(includeArchived: true), hasLength(1));
  });

  test('an account with no movements is deleted', () async {
    await accounts.delete('acc-1');
    expect(await accounts.getAccounts(includeArchived: true), isEmpty);
  });

  test('an account a recurring rule points at is refused', () async {
    // A rule is not a movement yet: counting movements alone let the delete
    // through and the foreign key threw a raw database error instead.
    await extras.saveRecurring(
      RecurringRule(
        id: 'r1',
        type: 'expense',
        amountMinor: 15000,
        currency: 'EGP',
        accountId: 'acc-1',
        payee: 'الإنترنت',
        frequency: RecurrenceFrequency.monthly,
        nextRunAt: DateTime(2027, 1, 1),
        createdAt: at,
      ),
    );

    await expectLater(
      accounts.delete('acc-1'),
      throwsA(
        isA<AccountInUseException>()
            .having((e) => e.recurringRuleCount, 'recurringRuleCount', 1)
            .having((e) => e.movementCount, 'movementCount', 0),
      ),
    );
    expect(
      await accounts.getAccounts(includeArchived: true),
      hasLength(1),
      reason: 'the account stays, because the rule still points at it',
    );
  });

  test('the refusal names both reasons when both are there', () async {
    await transactions.save(expense());
    await extras.saveRecurring(
      RecurringRule(
        id: 'r1',
        type: 'expense',
        amountMinor: 15000,
        currency: 'EGP',
        accountId: 'acc-1',
        payee: 'الإنترنت',
        frequency: RecurrenceFrequency.monthly,
        nextRunAt: DateTime(2027, 1, 1),
        createdAt: at,
      ),
    );

    await expectLater(
      accounts.delete('acc-1'),
      throwsA(
        isA<AccountInUseException>()
            .having((e) => e.hasMovements, 'hasMovements', isTrue)
            .having((e) => e.hasRecurringRules, 'hasRecurringRules', isTrue),
      ),
    );
  });

  test('deleting a transaction takes its split lines with it', () async {
    await transactions.save(expense());
    final categories = await db.select(db.categories).get();
    await extras.saveSplits('txn-1', [
      TxnSplit(
        id: 'split-1',
        txnId: 'txn-1',
        categoryId: categories.first.id,
        amountMinor: 20000,
      ),
    ]);

    await transactions.delete('txn-1');

    expect(await db.select(db.txnEntries).get(), isEmpty);
    expect(await db.select(db.txnSplits).get(), isEmpty);
  });

  test('deleteAll clears the split lines too', () async {
    await transactions.save(expense());
    final categories = await db.select(db.categories).get();
    await extras.saveSplits('txn-1', [
      TxnSplit(
        id: 'split-1',
        txnId: 'txn-1',
        categoryId: categories.first.id,
        amountMinor: 30000,
      ),
    ]);

    await transactions.deleteAll();

    expect(await db.select(db.txnEntries).get(), isEmpty);
    expect(await db.select(db.txnSplits).get(), isEmpty);
  });

  test('a transfer with no destination is refused, and nothing is stored', () async {
    final transfer = Txn(
      id: 'txn-t1',
      type: TxnType.transfer,
      amountMinor: 5000,
      currency: 'EGP',
      occurredAt: at,
      accountId: 'acc-1',
      createdAt: at,
      updatedAt: at,
    );

    await expectLater(
      transactions.save(transfer),
      throwsA(isA<InvalidTransferException>()),
    );
    expect(await db.select(db.txnEntries).get(), isEmpty);
  });

  test('a transfer to its own account is refused', () async {
    final transfer = Txn(
      id: 'txn-t2',
      type: TxnType.transfer,
      amountMinor: 5000,
      currency: 'EGP',
      occurredAt: at,
      accountId: 'acc-1',
      transferAccountId: 'acc-1',
      createdAt: at,
      updatedAt: at,
    );

    await expectLater(
      transactions.save(transfer),
      throwsA(isA<InvalidTransferException>()),
    );
    expect(await db.select(db.txnEntries).get(), isEmpty);
  });
}
