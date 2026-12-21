import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_account_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_transaction_repository.dart';
import 'package:joesph/domain/models/account.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/models/txn.dart';

/// A category the user writes themselves, and what happens to the money
/// already filed under it when they remove it.
void main() {
  late AppDatabase db;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository transactions;

  final at = DateTime(2026, 12, 20, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    categories = DriftCategoryRepository(db);
    transactions = DriftTransactionRepository(db);
    await categories.ensureDefaults();
    await DriftAccountRepository(db).save(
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

  tearDown(() async => db.close());

  Category custom({
    String id = 'cat-coffee',
    String name = 'قهوة',
    CategoryKind kind = CategoryKind.expense,
  }) => Category(
    id: id,
    name: name,
    kind: kind,
    colorHex: '#2857EC',
    iconKey: 'restaurant',
    createdAt: at,
  );

  Future<void> spend(String id, String? categoryId) => transactions.save(
    Txn(
      id: id,
      type: TxnType.expense,
      amountMinor: 2500,
      currency: 'EGP',
      occurredAt: at,
      accountId: 'acc-1',
      categoryId: categoryId,
      createdAt: at,
      updatedAt: at,
    ),
  );

  test('a category the user writes is saved and listed under its own kind', () async {
    await categories.save(custom());

    final expenses = await categories.getCategories(kind: CategoryKind.expense);
    final incomes = await categories.getCategories(kind: CategoryKind.income);

    expect(expenses.map((c) => c.id), contains('cat-coffee'));
    expect(incomes.map((c) => c.id), isNot(contains('cat-coffee')));
    final saved = await categories.findById('cat-coffee');
    expect(saved?.name, 'قهوة');
    expect(saved?.colorHex, '#2857EC');
    expect(saved?.iconKey, 'restaurant');
  });

  test('editing keeps the id, so the money stays attached', () async {
    await categories.save(custom());
    await spend('txn-1', 'cat-coffee');

    await categories.save(custom().copyWith(name: 'قهوة الصبح'));

    final saved = await categories.findById('cat-coffee');
    expect(saved?.name, 'قهوة الصبح');
    expect(await categories.transactionCount('cat-coffee'), 1);
  });

  test('the count is per category, not the whole ledger', () async {
    await categories.save(custom());
    await categories.save(custom(id: 'cat-tea', name: 'شاي'));
    await spend('txn-1', 'cat-coffee');
    await spend('txn-2', 'cat-coffee');
    await spend('txn-3', 'cat-tea');
    await spend('txn-4', null);

    expect(await categories.transactionCount('cat-coffee'), 2);
    expect(await categories.transactionCount('cat-tea'), 1);
  });

  test('deleting with a chosen category moves every transaction there', () async {
    await categories.save(custom());
    await spend('txn-1', 'cat-coffee');
    await spend('txn-2', 'cat-coffee');

    await categories.remove('cat-coffee', reassignTo: 'cat-food');

    expect(await categories.findById('cat-coffee'), isNull);
    final moved = await transactions.findById('txn-1');
    expect(moved?.categoryId, 'cat-food');
    expect((await transactions.findById('txn-2'))?.categoryId, 'cat-food');
    // Nothing was deleted with it.
    expect(await transactions.findById('txn-1'), isNotNull);
  });

  test('deleting without a destination leaves the money uncategorised', () async {
    await categories.save(custom());
    await spend('txn-1', 'cat-coffee');

    await categories.remove('cat-coffee');

    expect(await categories.findById('cat-coffee'), isNull);
    final kept = await transactions.findById('txn-1');
    expect(kept, isNotNull);
    expect(kept?.categoryId, isNull);
  });

  test('the starter categories are never removed by a delete of another one', () async {
    await categories.save(custom());
    await categories.remove('cat-coffee');

    final left = await categories.getCategories();
    expect(left.map((c) => c.id), contains('cat-food'));
    expect(left.length, 12);
  });

  test('an income category takes income and leaves expenses alone', () async {
    await categories.save(custom(id: 'cat-bonus', name: 'بونص', kind: CategoryKind.income));
    await spend('txn-1', 'cat-food');
    await transactions.save(
      Txn(
        id: 'txn-in',
        type: TxnType.income,
        amountMinor: 100000,
        currency: 'EGP',
        occurredAt: at,
        accountId: 'acc-1',
        categoryId: 'cat-bonus',
        createdAt: at,
        updatedAt: at,
      ),
    );

    await categories.remove('cat-bonus', reassignTo: 'cat-salary');

    expect((await transactions.findById('txn-in'))?.categoryId, 'cat-salary');
    expect((await transactions.findById('txn-1'))?.categoryId, 'cat-food');
  });
}
