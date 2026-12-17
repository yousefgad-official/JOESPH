import 'package:drift/drift.dart';

import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/txn.dart';

/// Accounts. Money is stored in minor units (piastres) as integers.
@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get type => textEnum<AccountType>()();
  IntColumn get openingBalanceMinor => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get colorHex => text().withDefault(const Constant('#D9A441'))();
  TextColumn get iconKey => text().withDefault(const Constant('wallet'))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TxnRow')
@TableIndex(name: 'idx_txn_occurred_at', columns: {#occurredAt})
@TableIndex(name: 'idx_txn_account', columns: {#accountId})
@TableIndex(name: 'idx_txn_category', columns: {#categoryId})
class TxnEntries extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<TxnType>()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get categoryId =>
      text().nullable().references(Categories, #id)();
  TextColumn get transferAccountId =>
      text().nullable().references(Accounts, #id)();
  TextColumn get payee => text().nullable().withLength(max: 120)();
  TextColumn get note => text().nullable().withLength(max: 500)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'transactions';

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BudgetRow')
@TableIndex(name: 'idx_budget_period', columns: {#periodKey})
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get periodKey => text().withLength(min: 7, max: 7)();
  TextColumn get categoryId =>
      text().nullable().references(Categories, #id)();
  IntColumn get limitMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SettingRow')
class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
