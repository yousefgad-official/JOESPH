import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/txn.dart';

/// The balance is computed twice: once in SQL (watchBalances, one query over
/// every account) and once in Dart (`Txn.sourceDeltaMinor`, the signed effect of
/// a movement on its account). Two implementations of one rule drift apart
/// silently, so this holds them together: for a mixed set of movements, the SQL
/// balance of every account must equal its opening balance plus the sum of the
/// Dart deltas that touch it.
void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository transactions;

  final at = DateTime(2026, 12, 1, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    accounts = DriftAccountRepository(db);
    transactions = DriftTransactionRepository(db);
    await DriftCategoryRepository(db).ensureDefaults();
    for (final entry in {
      'cash': ('المحفظة', 500000),
      'bank': ('البنك', 1000000),
      'old': ('حساب قديم', 250000),
    }.entries) {
      await accounts.save(
        Account(
          id: entry.key,
          name: entry.value.$1,
          type: AccountType.cash,
          openingBalanceMinor: entry.value.$2,
          currency: 'EGP',
          archived: entry.key == 'old',
          createdAt: at,
          updatedAt: at,
        ),
      );
    }
  });

  tearDown(() async {
    await db.close();
  });

  Txn movement(
    String id,
    TxnType type,
    int amountMinor, {
    required String accountId,
    String? transferAccountId,
  }) => Txn(
    id: id,
    type: type,
    amountMinor: amountMinor,
    currency: 'EGP',
    occurredAt: at,
    accountId: accountId,
    transferAccountId: transferAccountId,
    createdAt: at,
    updatedAt: at,
  );

  test('the SQL balance is the opening balance plus the Dart deltas', () async {
    final movements = [
      movement('t1', TxnType.income, 250000, accountId: 'cash'),
      movement('t2', TxnType.expense, 75000, accountId: 'cash'),
      movement(
        't3',
        TxnType.transfer,
        100000,
        accountId: 'cash',
        transferAccountId: 'bank',
      ),
      movement('t4', TxnType.expense, 40000, accountId: 'bank'),
      movement('t5', TxnType.income, 9000, accountId: 'old'),
    ];
    for (final txn in movements) {
      await transactions.save(txn);
    }

    final balances = await accounts.watchBalances(includeArchived: true).first;
    final opening = {
      'cash': 500000,
      'bank': 1000000,
      'old': 250000,
    };

    for (final entry in balances) {
      final id = entry.account.id;
      var expected = opening[id]!;
      for (final txn in movements) {
        if (txn.accountId == id) {
          expected += txn.sourceDeltaMinor;
        }
        // A transfer also moves money into its destination.
        if (txn.type == TxnType.transfer && txn.transferAccountId == id) {
          expected += txn.amountMinor;
        }
      }
      expect(
        entry.balanceMinor,
        expected,
        reason: 'the SQL balance and the Dart delta disagree for $id',
      );
    }

    // And the numbers the app shows: the sum of the balances.
    // cash 575000, bank 1060000, old 259000: the transfer moved money between
    // two of the user's own accounts, so the total only moves by the rest.
    expect(
      balances.fold<int>(0, (sum, item) => sum + item.balanceMinor),
      575000 + 1060000 + 259000,
    );
  });
}
