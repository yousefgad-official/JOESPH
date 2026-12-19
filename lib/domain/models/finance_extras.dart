import 'account.dart';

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
    this.dueDay,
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

  /// The day of the month the user picked, kept across short months.
  final int? dueDay;
  final bool active;
  final DateTime createdAt;

  /// The next occurrence after [from], keeping the day of the month where it
  /// can.
  ///
  /// DateTime normalises an impossible day forward: 31 January plus a month
  /// would be 3 March, so a rule set for the end of the month would walk out of
  /// its own month. The day is clamped to the last day of the month it lands in
  /// instead.
  DateTime nextAfter(DateTime from) => switch (frequency) {
    RecurrenceFrequency.weekly => from.add(const Duration(days: 7)),
    // The day comes from the rule, not from the date it last landed on: a
    // rule for the 31st clamps to 28 February and would otherwise stay on the
    // 28th for every month after it.
    RecurrenceFrequency.monthly => _onDay(
      from.year,
      from.month + 1,
      dueDay ?? from.day,
    ),
    RecurrenceFrequency.yearly => _onDay(
      from.year + 1,
      from.month,
      dueDay ?? from.day,
    ),
  };

  static DateTime _onDay(int year, int month, int day) {
    // Day zero of the following month is the last day of this one.
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }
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
    required this.owedToMeMinor,
    required this.liabilitiesMinor,
    required this.savingsMinor,
  });

  /// What the accounts actually hold. A debt someone owes the user is not in
  /// here: that money is not in any account yet, and it has its own line.
  final int assetsMinor;

  /// Money the user lent out and has not got back. It counts towards the
  /// total, because it is worth something, but never as an account balance.
  final int owedToMeMinor;

  final int liabilitiesMinor;
  final int savingsMinor;

  int get totalMinor =>
      assetsMinor + owedToMeMinor + savingsMinor - liabilitiesMinor;
}

/// Net worth from what the app already shows: the accounts, the debts that are
/// still open, and what has been put aside.
///
/// One function, because the same arithmetic in two places drifts: a screen and
/// a stored total were once worked out separately and disagreed. A debt the
/// user is owed counts towards the total on its own line, a debt they owe
/// counts against them, and neither is mixed into the account balances.
NetWorth computeNetWorth({
  required List<AccountBalance> balances,
  required List<Debt> debts,
  required List<SavingsGoal> goals,
}) {
  var assets = 0;
  for (final entry in balances) {
    if (entry.account.archived) continue;
    assets += entry.balanceMinor;
  }
  var liabilities = 0;
  var owedToMe = 0;
  for (final debt in debts) {
    if (debt.settled) continue;
    if (debt.iOwe) {
      liabilities += debt.amountMinor;
    } else {
      owedToMe += debt.amountMinor;
    }
  }
  final savings = goals.fold<int>(0, (sum, goal) => sum + goal.savedMinor);
  return NetWorth(
    assetsMinor: assets,
    owedToMeMinor: owedToMe,
    liabilitiesMinor: liabilities,
    savingsMinor: savings,
  );
}
