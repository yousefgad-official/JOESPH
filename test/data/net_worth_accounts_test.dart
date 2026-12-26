import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_finance_extras_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/finance_extras.dart';

/// The net-worth card called the accounts line "الأرصدة" and put a debt the
/// user is owed inside it, so the line said 1,200.00 while the accounts held
/// 1,000.00. The number on that line has to be the accounts.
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

  test('a debt the user is owed is not shown as an account balance', () async {
    await repository.saveDebt(
      Debt(
        id: 'd9',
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

    expect(
      worth.assetsMinor,
      100000,
      reason: 'the accounts hold 1,000.00 and nothing else; the debt is not in '
          'an account yet',
    );
    expect(
      worth.totalMinor,
      120000,
      reason: 'the money the user is owed still counts towards the total',
    );
  });
}
