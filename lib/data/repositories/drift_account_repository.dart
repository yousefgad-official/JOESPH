import 'package:drift/drift.dart';

import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../db/app_database.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    final query = _db.select(_db.accounts)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    if (!includeArchived) {
      query.where((t) => t.archived.equals(false));
    }
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Stream<List<AccountBalance>> watchBalances({bool includeArchived = false}) {
    // One query: the opening balance plus every movement that touches the
    // account, where a transfer counts in on the receiving side.
    final query = _db.customSelect(
      '''
SELECT a.id AS id,
       a.name AS name,
       a.type AS type,
       a.opening_balance_minor AS opening_balance_minor,
       a.currency AS currency,
       a.archived AS archived,
       a.created_at AS created_at,
       a.updated_at AS updated_at,
       a.opening_balance_minor + COALESCE(SUM(
         CASE t.type
           WHEN 'income' THEN t.amount_minor
           WHEN 'expense' THEN -t.amount_minor
           WHEN 'transfer' THEN
             CASE WHEN t.account_id = a.id THEN -t.amount_minor
                  ELSE t.amount_minor END
           ELSE 0
         END), 0) AS balance_minor
FROM accounts a
LEFT JOIN transactions t
  ON t.account_id = a.id
  OR (t.type = 'transfer' AND t.transfer_account_id = a.id)
WHERE (? = 1 OR a.archived = 0)
GROUP BY a.id
ORDER BY a.archived ASC, a.created_at ASC
''',
      variables: [Variable.withBool(includeArchived)],
      readsFrom: {_db.accounts, _db.txnEntries},
    );

    return query.watch().map((rows) {
      return rows.map((row) {
        final account = Account(
          id: row.read<String>('id'),
          name: row.read<String>('name'),
          type: AccountType.values.byName(row.read<String>('type')),
          openingBalanceMinor: row.read<int>('opening_balance_minor'),
          currency: row.read<String>('currency'),
          archived: row.read<int>('archived') != 0,
          createdAt: _secondsToDate(row.read<int>('created_at')),
          updatedAt: _secondsToDate(row.read<int>('updated_at')),
        );
        return AccountBalance(
          account: account,
          balanceMinor: row.read<int>('balance_minor'),
        );
      }).toList(growable: false);
    });
  }

  @override
  Future<List<Account>> getAccounts({bool includeArchived = false}) async {
    final query = _db.select(_db.accounts)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    if (!includeArchived) {
      query.where((t) => t.archived.equals(false));
    }
    final rows = await query.get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<Account?> findById(String id) async {
    final row = await (_db.select(
      _db.accounts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(Account account) async {
    await _db
        .into(_db.accounts)
        .insertOnConflictUpdate(
          AccountsCompanion.insert(
            id: account.id,
            name: account.name,
            type: account.type,
            currency: account.currency,
            createdAt: account.createdAt,
            updatedAt: account.updatedAt,
            openingBalanceMinor: Value(account.openingBalanceMinor),
            archived: Value(account.archived),
          ),
        );
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
      AccountsCompanion(archived: Value(archived), updatedAt: Value(DateTime.now())),
    );
  }

  @override
  Future<void> delete(String id) async {
    // An account that something still points at cannot go: the foreign key
    // would reject the delete, and the old bare delete left the caller with a
    // raw database error and no idea what happened. Count every table that
    // carries an account_id - movements, both sides of a transfer, and the
    // recurring rules that have not posted yet - and refuse with a reason the
    // screen can name.
    final movementsTable = _db.txnEntries.actualTableName;
    final counted = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM "$movementsTable" '
          'WHERE account_id = ? OR transfer_account_id = ?',
          variables: [Variable.withString(id), Variable.withString(id)],
        )
        .getSingle();
    final movements = counted.read<int>('c');

    final rulesTable = _db.recurringRules.actualTableName;
    final rules = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM "$rulesTable" WHERE account_id = ?',
          variables: [Variable.withString(id)],
        )
        .getSingle();
    final ruleCount = rules.read<int>('c');

    if (movements > 0 || ruleCount > 0) {
      throw AccountInUseException(movements, recurringRuleCount: ruleCount);
    }
    await (_db.delete(_db.accounts)..where((t) => t.id.equals(id))).go();
  }

  Account _toDomain(AccountRow row) => Account(
    id: row.id,
    name: row.name,
    type: row.type,
    openingBalanceMinor: row.openingBalanceMinor,
    currency: row.currency,
    archived: row.archived,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

DateTime _secondsToDate(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
