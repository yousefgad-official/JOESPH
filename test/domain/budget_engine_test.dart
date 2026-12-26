import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/budget_engine.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/models/txn.dart';

void main() {
  final now = DateTime(2026, 12, 5);

  Category category(String id, String name) => Category(
    id: id,
    name: name,
    kind: CategoryKind.expense,
    colorHex: '#D9A441',
    iconKey: 'wallet',
    createdAt: now,
  );

  Txn txn({
    required String id,
    required TxnType type,
    required int amountMinor,
    String? categoryId,
    String accountId = 'acc-1',
  }) => Txn(
    id: id,
    type: type,
    amountMinor: amountMinor,
    currency: 'EGP',
    occurredAt: now,
    accountId: accountId,
    categoryId: categoryId,
    createdAt: now,
    updatedAt: now,
  );

  Budget budget({String? categoryId, int limit = 100000}) => Budget(
    id: 'b-${categoryId ?? 'all'}',
    periodKey: '2026-12',
    categoryId: categoryId,
    limitMinor: limit,
    currency: 'EGP',
    createdAt: now,
    updatedAt: now,
  );

  final categories = {
    'food': category('food', 'طعام'),
    'bills': category('bills', 'فواتير'),
  };

  test('overall budget counts every expense and no income', () {
    final progress = BudgetEngine.progress(
      budgets: [budget()],
      monthTransactions: [
        txn(id: '1', type: TxnType.expense, amountMinor: 30000, categoryId: 'food'),
        txn(id: '2', type: TxnType.expense, amountMinor: 20000, categoryId: 'bills'),
        txn(id: '3', type: TxnType.income, amountMinor: 500000, categoryId: 'food'),
      ],
      categoriesById: categories,
    ).single;

    expect(progress.spentMinor, 50000);
    expect(progress.remainingMinor, 50000);
    expect(progress.percent, 50);
    expect(progress.level, BudgetAlertLevel.at50);
    expect(progress.isOverBudget, isFalse);
  });

  test('transfers never count as spending', () {
    final progress = BudgetEngine.progress(
      budgets: [budget(limit: 100000)],
      monthTransactions: [
        txn(id: '1', type: TxnType.transfer, amountMinor: 80000),
        txn(id: '2', type: TxnType.expense, amountMinor: 10000, categoryId: 'food'),
      ],
      categoriesById: categories,
    ).single;

    expect(progress.spentMinor, 10000);
  });

  test('category budget measures only its own category', () {
    final progress = BudgetEngine.progress(
      budgets: [budget(categoryId: 'food', limit: 40000)],
      monthTransactions: [
        txn(id: '1', type: TxnType.expense, amountMinor: 30000, categoryId: 'food'),
        txn(id: '2', type: TxnType.expense, amountMinor: 25000, categoryId: 'bills'),
      ],
      categoriesById: categories,
    ).single;

    expect(progress.spentMinor, 30000);
    expect(progress.percent, 75);
    expect(progress.level, BudgetAlertLevel.at75);
    expect(progress.categoryLabel, 'طعام');
  });

  test('alert levels step at 50, 75, 90 and 100', () {
    BudgetAlertLevel levelFor(int spent) => BudgetEngine.progress(
      budgets: [budget(limit: 10000)],
      monthTransactions: [
        txn(id: 'x', type: TxnType.expense, amountMinor: spent, categoryId: 'food'),
      ],
      categoriesById: categories,
    ).single.level;

    expect(levelFor(4999), BudgetAlertLevel.none);
    expect(levelFor(5000), BudgetAlertLevel.at50);
    expect(levelFor(7499), BudgetAlertLevel.at50);
    expect(levelFor(7500), BudgetAlertLevel.at75);
    expect(levelFor(9000), BudgetAlertLevel.at90);
    expect(levelFor(10000), BudgetAlertLevel.exceeded);
    expect(levelFor(13000), BudgetAlertLevel.exceeded);
  });

  test('an overspent budget reports a negative remainder and clamps the bar', () {
    final progress = BudgetEngine.progress(
      budgets: [budget(limit: 10000)],
      monthTransactions: [
        txn(id: 'x', type: TxnType.expense, amountMinor: 13250, categoryId: 'food'),
      ],
      categoriesById: categories,
    ).single;

    expect(progress.remainingMinor, -3250);
    expect(progress.isOverBudget, isTrue);
    expect(progress.percent, 133);
    expect(progress.ratio, 1.0);
  });

  test('the overall budget is listed before category budgets', () {
    final progress = BudgetEngine.progress(
      budgets: [budget(categoryId: 'food'), budget()],
      monthTransactions: const [],
      categoriesById: categories,
    );
    expect(progress.first.budget.isOverall, isTrue);
  });

  test('worstLevel reports the most severe budget', () {
    final progress = BudgetEngine.progress(
      budgets: [budget(), budget(categoryId: 'food', limit: 1000)],
      monthTransactions: [
        txn(id: 'x', type: TxnType.expense, amountMinor: 2000, categoryId: 'food'),
      ],
      categoriesById: categories,
    );
    expect(BudgetEngine.worstLevel(progress), BudgetAlertLevel.exceeded);
  });
}
