/// Which way a debt points.
enum DebtDirection { owedByMe, owedToMe }

/// Something the user owes, or is owed. Nothing here is judged or scored.
class Debt {
  const Debt({
    required this.id,
    required this.name,
    this.counterparty,
    required this.amountMinor,
    required this.currency,
    required this.direction,
    this.dueDate,
    this.settled = false,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? counterparty;
  final int amountMinor;
  final String currency;
  final DebtDirection direction;
  final DateTime? dueDate;
  final bool settled;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get iOwe => direction == DebtDirection.owedByMe;
}

/// A savings goal and what has been put aside for it.
class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetMinor,
    required this.savedMinor,
    required this.currency,
    this.targetDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final int targetMinor;
  final int savedMinor;
  final String currency;
  final DateTime? targetDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get progress =>
      targetMinor <= 0 ? 0 : (savedMinor / targetMinor).clamp(0, 1);
  bool get reached => targetMinor > 0 && savedMinor >= targetMinor;
  int get remaining => (targetMinor - savedMinor).clamp(0, targetMinor);
}

/// How often a recurring rule repeats.
enum RecurrenceFrequency { weekly, monthly, yearly }

/// A rule that records the same transaction again on a schedule.
class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.currency,
    required this.accountId,
    this.categoryId,
    this.payee,
    required this.frequency,
    required this.nextRunAt,
    this.active = true,
    required this.createdAt,
  });

  final String id;

  /// "income" or "expense", matching the transaction type names.
  final String type;
  final int amountMinor;
  final String currency;
  final String accountId;
  final String? categoryId;
  final String? payee;
  final RecurrenceFrequency frequency;
  final DateTime nextRunAt;
  final bool active;
  final DateTime createdAt;

  /// The next occurrence after [from], keeping the day of the month where it can.
  DateTime nextAfter(DateTime from) => switch (frequency) {
    RecurrenceFrequency.weekly => from.add(const Duration(days: 7)),
    RecurrenceFrequency.monthly => DateTime(from.year, from.month + 1, from.day),
    RecurrenceFrequency.yearly => DateTime(from.year + 1, from.month, from.day),
  };
}

/// One category's share of a split transaction.
class TxnSplit {
  const TxnSplit({
    required this.id,
    required this.txnId,
    required this.categoryId,
    required this.amountMinor,
  });

  final String id;
  final String txnId;
  final String categoryId;
  final int amountMinor;
}

/// What the user is worth, put together from the parts the app already knows.
class NetWorth {
  const NetWorth({
    required this.assetsMinor,
    required this.liabilitiesMinor,
    required this.savingsMinor,
  });

  final int assetsMinor;
  final int liabilitiesMinor;
  final int savingsMinor;

  int get totalMinor => assetsMinor + savingsMinor - liabilitiesMinor;
}
