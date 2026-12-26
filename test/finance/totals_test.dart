import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/finance/totals.dart';
import 'package:joesph/domain/models/txn.dart';

Txn txn(String id, TxnType type, int amount) {
  final now = DateTime(2026, 12, 17);
  return Txn(
    id: id,
    type: type,
    amountMinor: amount,
    currency: 'EGP',
    occurredAt: now,
    accountId: 'acc-cash',
    transferAccountId: type == TxnType.transfer ? 'acc-bank' : null,
    createdAt: now,
    updatedAt: now,
  );
}

/// One rule, one place: the dashboard tile, the reports tab and the exported
/// PDF all read their numbers from [totalsOf], so this test protects every
/// screen at once.
void main() {
  test('a transfer is neither income nor expense', () {
    final totals = totalsOf([
      txn('a', TxnType.income, 30000),
      txn('b', TxnType.expense, 12000),
      txn('c', TxnType.transfer, 20000),
    ]);
    expect(totals.incomeMinor, 30000);
    expect(totals.expenseMinor, 12000);
    expect(totals.netMinor, 18000);
  });

  test('no transactions means no totals, not a crash', () {
    final totals = totalsOf(const <Txn>[]);
    expect(totals.incomeMinor, 0);
    expect(totals.expenseMinor, 0);
  });

  test('the same rows always give the same answer', () {
    final rows = [
      txn('a', TxnType.income, 1000),
      txn('b', TxnType.income, 2500),
      txn('c', TxnType.expense, 500),
    ];
    expect(totalsOf(rows).incomeMinor, totalsOf(rows.reversed).incomeMinor);
    expect(totalsOf(rows).expenseMinor, totalsOf(rows.reversed).expenseMinor);
  });
}
