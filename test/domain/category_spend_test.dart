import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/budget_engine.dart';
import 'package:joesph/domain/finance/category_spend.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/domain/models/category.dart';
import 'package:joesph/domain/models/finance_extras.dart';
import 'package:joesph/domain/models/txn.dart';

/// A split transaction has to charge each of its categories, and the budget
/// screen and the category chart have to agree on the number.
void main() {
  final at = DateTime(2026, 12, 1, 9);

  Txn expense({
    required String id,
    required int amountMinor,
    String? categoryId,
  }) => Txn(
    id: id,
    type: TxnType.expense,
    amountMinor: amountMinor,
    currency: 'EGP',
    occurredAt: at,
    accountId: 'acc',
    categoryId: categoryId,
    createdAt: at,
    updatedAt: at,
  );

  TxnSplit split(String id, String txnId, String categoryId, int amountMinor) =>
      TxnSplit(
        id: id,
        txnId: txnId,
        categoryId: categoryId,
        amountMinor: amountMinor,
      );

  Category category(String id, String name) => Category(
    id: id,
    name: name,
    kind: CategoryKind.expense,
    colorHex: '#D9A441',
    iconKey: 'food',
    createdAt: at,
  );

  test('a split transaction charges each category its own line', () {
    final transactions = [
      expense(id: 't1', amountMinor: 30000, categoryId: 'food'),
    ];
    final splits = {
      't1': [
        split('s1', 't1', 'food', 20000),
        split('s2', 't1', 'transport', 10000),
      ],
    };

    final breakdown = spendBreakdown(transactions, splits);

    // Not 300 in food: 200 in food and 100 in transport.
    expect(breakdown.byCategory['food'], 20000);
    expect(breakdown.byCategory['transport'], 10000);
    expect(breakdown.totalMinor, 30000);
    expect(breakdown.uncategorisedMinor, 0);
  });

  test('a transaction with no splits falls back to its category', () {
    final breakdown = spendBreakdown([
      expense(id: 't1', amountMinor: 12500, categoryId: 'food'),
    ], const {});

    expect(breakdown.byCategory['food'], 12500);
    expect(breakdown.totalMinor, 12500);
  });

  test('spending with no category is counted, not dropped', () {
    final breakdown = spendBreakdown([
      expense(id: 't1', amountMinor: 4000),
    ], const {});

    expect(breakdown.uncategorisedMinor, 4000);
    expect(breakdown.totalMinor, 4000);
    expect(breakdown.byCategory, isEmpty);
  });

  test('income and transfers never count as spending', () {
    final transfer = Txn(
      id: 't2',
      type: TxnType.transfer,
      amountMinor: 90000,
      currency: 'EGP',
      occurredAt: at,
      accountId: 'acc',
      transferAccountId: 'acc2',
      createdAt: at,
      updatedAt: at,
    );
    final income = Txn(
      id: 't3',
      type: TxnType.income,
      amountMinor: 500000,
      currency: 'EGP',
      occurredAt: at,
      accountId: 'acc',
      createdAt: at,
      updatedAt: at,
    );

    final breakdown = spendBreakdown([transfer, income], const {});
    expect(breakdown.totalMinor, 0);
    expect(breakdown.byCategory, isEmpty);
  });

  test('the food budget sees the split share, not the whole transaction', () {
    final transactions = [
      expense(id: 't1', amountMinor: 30000, categoryId: 'food'),
    ];
    final splits = {
      't1': [
        split('s1', 't1', 'food', 20000),
        split('s2', 't1', 'transport', 10000),
      ],
    };
    final categories = {
      'food': category('food', 'طعام'),
      'transport': category('transport', 'مواصلات'),
    };
    final budgets = [
      Budget(
        id: 'b1',
        periodKey: '2026-12',
        limitMinor: 25000,
        currency: 'EGP',
        categoryId: 'food',
        createdAt: at,
        updatedAt: at,
      ),
      Budget(
        id: 'b2',
        periodKey: '2026-12',
        limitMinor: 100000,
        currency: 'EGP',
        createdAt: at,
        updatedAt: at,
      ),
    ];

    final progress = BudgetEngine.progress(
      budgets: budgets,
      monthTransactions: transactions,
      categoriesById: categories,
      splitsByTxn: splits,
    );

    final food = progress.firstWhere((item) => item.budget.id == 'b1');
    final overall = progress.firstWhere((item) => item.budget.id == 'b2');
    expect(food.spentMinor, 20000);
    // The overall budget still measures the money that actually left.
    expect(overall.spentMinor, 30000);

    // The chart and the budget read one rule, so their numbers are equal.
    final breakdown = spendBreakdown(transactions, splits);
    expect(breakdown.byCategory['food'], food.spentMinor);
    expect(breakdown.totalMinor, overall.spentMinor);
  });
}
