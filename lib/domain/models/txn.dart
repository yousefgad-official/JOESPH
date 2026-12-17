/// A movement of money.
///
/// A [TxnType.transfer] moves money between two accounts and is deliberately
/// excluded from every income and expense total in the app.
enum TxnType { income, expense, transfer }

class Txn {
  const Txn({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.currency,
    required this.occurredAt,
    required this.accountId,
    this.categoryId,
    this.transferAccountId,
    this.payee,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final TxnType type;
  final int amountMinor;
  final String currency;
  final DateTime occurredAt;
  final String accountId;
  final String? categoryId;

  /// Destination account, only set for [TxnType.transfer].
  final String? transferAccountId;
  final String? payee;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get affectsIncome => type == TxnType.income;
  bool get affectsExpense => type == TxnType.expense;
  bool get isTransfer => type == TxnType.transfer;

  /// Signed effect on the source account.
  int get sourceDeltaMinor => switch (type) {
    TxnType.income => amountMinor,
    TxnType.expense => -amountMinor,
    TxnType.transfer => -amountMinor,
  };

  Txn copyWith({
    TxnType? type,
    int? amountMinor,
    String? currency,
    DateTime? occurredAt,
    String? accountId,
    String? categoryId,
    bool clearCategory = false,
    String? transferAccountId,
    bool clearTransferAccount = false,
    String? payee,
    String? note,
    DateTime? updatedAt,
  }) {
    return Txn(
      id: id,
      type: type ?? this.type,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      occurredAt: occurredAt ?? this.occurredAt,
      accountId: accountId ?? this.accountId,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      transferAccountId: clearTransferAccount
          ? null
          : (transferAccountId ?? this.transferAccountId),
      payee: payee ?? this.payee,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Income and expense totals for one month, transfers excluded.
class MonthlyTotals {
  const MonthlyTotals({
    required this.periodKey,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final String periodKey;
  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;
}

/// Expense total for one category in a month.
class CategorySpend {
  const CategorySpend({
    required this.categoryId,
    required this.label,
    required this.colorHex,
    required this.totalMinor,
  });

  final String categoryId;
  final String label;
  final String colorHex;
  final int totalMinor;
}
