import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../design/app_segmented.dart';
import '../../core/format/money.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/account.dart';
import '../../domain/models/finance_extras.dart';
import '../../domain/models/txn.dart';
import '../common/confirm_delete.dart';
import '../common/dialog_utils.dart';
import '../common/section_card.dart';
import '../common/toast.dart';

/// Debts the user owes or is owed.
class DebtsTab extends ConsumerWidget {
  const DebtsTab({super.key});

  Future<void> addDebt(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final name = TextEditingController();
    final amount = TextEditingController();
    var iOwe = true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(strings.t(L.newDebt)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: strings.t(L.debtName)),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: strings.t(L.amount)),
              ),
              const SizedBox(height: Space.m),
              AppSegmented<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(strings.t(L.iOwe))),
                  ButtonSegment(
                    value: false,
                    label: Text(strings.t(L.owedToMe)),
                  ),
                ],
                selected: {iOwe},
                onSelectionChanged: (value) =>
                    setState(() => iOwe = value.first),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t(L.save)),
            ),
          ],
        ),
      ),
    );
    if (saved != true) {
      releaseControllers([name, amount]);
      return;
    }
    final minor = Money.tryParse(amount.text, ref.read(currencyProvider))?.minor;
    if (minor == null || minor <= 0 || name.text.trim().isEmpty) {
      if (context.mounted) showToast(context, strings.t(L.required));
      releaseControllers([name, amount]);
      return;
    }
    final now = DateTime.now();
    await ref
        .read(financeExtrasRepositoryProvider)
        .saveDebt(
          Debt(
            id: const Uuid().v4(),
            name: name.text.trim(),
            amountMinor: minor,
            currency: ref.read(currencyProvider),
            direction: iOwe ? DebtDirection.owedByMe : DebtDirection.owedToMe,
            createdAt: now,
            updatedAt: now,
          ),
        );
    releaseControllers([name, amount]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final debts = ref.watch(debtsProvider).value ?? const <Debt>[];

    if (debts.isEmpty) {
      return Center(
        child: SectionCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.handshake_outlined,
                size: 40,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(height: Space.m),
              Text(strings.t(L.emptyDebts), style: theme.textTheme.titleMedium),
              const SizedBox(height: Space.m),
              FilledButton.icon(
                onPressed: () => addDebt(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: Text(strings.t(L.newDebt)),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 96,
      ),
      itemCount: debts.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.s),
      itemBuilder: (context, index) {
        final debt = debts[index];
        return SectionCard(
          padding: const EdgeInsets.all(Space.m),
          child: Row(
            children: [
              Icon(
                debt.iOwe ? Icons.call_made : Icons.call_received,
                color: debt.iOwe
                    ? theme.colorScheme.error
                    : theme.colorScheme.secondary,
                size: 20,
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: debt.settled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${debt.iOwe ? strings.t(L.iOwe) : strings.t(L.owedToMe)}'
                      ' · ${Numerals.of(Money(debt.amountMinor, debt.currency).format(), isArabic: strings.isArabic)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => ref
                    .read(financeExtrasRepositoryProvider)
                    .setDebtSettled(debt.id, !debt.settled),
                child: Text(
                  debt.settled ? strings.t(L.reopen) : strings.t(L.markDone),
                ),
              ),
              IconButton(
                tooltip: strings.t(L.delete),
                onPressed: () async {
                  if (!await confirmDelete(context, what: debt.name)) return;
                  await ref
                      .read(financeExtrasRepositoryProvider)
                      .deleteDebt(debt.id);
                },
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Savings goals with a progress bar and a quick deposit.
class GoalsTab extends ConsumerWidget {
  const GoalsTab({super.key});

  Future<void> addGoal(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final name = TextEditingController();
    final target = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t(L.newGoal)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: strings.t(L.goalName)),
            ),
            const SizedBox(height: Space.m),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: strings.t(L.goalTarget)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    );
    if (saved != true) return;
    final minor = Money.tryParse(target.text, ref.read(currencyProvider))?.minor;
    if (minor == null || minor <= 0 || name.text.trim().isEmpty) {
      if (context.mounted) showToast(context, strings.t(L.required));
      releaseControllers([name, target]);
      return;
    }
    final now = DateTime.now();
    await ref
        .read(financeExtrasRepositoryProvider)
        .saveGoal(
          SavingsGoal(
            id: const Uuid().v4(),
            name: name.text.trim(),
            targetMinor: minor,
            savedMinor: 0,
            currency: ref.read(currencyProvider),
            createdAt: now,
            updatedAt: now,
          ),
        );
    releaseControllers([name, target]);
  }

  Future<void> deposit(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
  ) async {
    final strings = context.strings;
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t(L.addToGoal)),
        content: TextField(
          controller: amount,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: strings.t(L.amount)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    );
    if (ok == true) {
      final minor = Money.tryParse(amount.text, ref.read(currencyProvider))?.minor;
      if (minor != null && minor > 0) {
        await ref
            .read(financeExtrasRepositoryProvider)
            .addToGoal(goal.id, minor);
      }
    }
    releaseControllers([amount]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final goals =
        ref.watch(savingsGoalsProvider).value ?? const <SavingsGoal>[];

    if (goals.isEmpty) {
      return Center(
        child: SectionCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.savings_outlined,
                size: 40,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(height: Space.m),
              Text(strings.t(L.emptyGoals), style: theme.textTheme.titleMedium),
              const SizedBox(height: Space.m),
              FilledButton.icon(
                onPressed: () => addGoal(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: Text(strings.t(L.newGoal)),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 96,
      ),
      itemCount: goals.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.s),
      itemBuilder: (context, index) {
        final goal = goals[index];
        return SectionCard(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${Numerals.of(Money(goal.savedMinor, goal.currency).format(), isArabic: strings.isArabic)} / '
                    '${Numerals.of(Money(goal.targetMinor, goal.currency).format(), isArabic: strings.isArabic)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: goal.progress,
                  minHeight: 6,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  // Arabic-Indic digits are wider than Latin ones, and the
                  // amount plus the button overflowed the row by 70 pixels
                  // once the amount started reading in them. The text takes
                  // what is left and wraps instead of pushing the button off.
                  Expanded(
                    child: Text(
                      goal.reached
                          ? strings.t(L.goalReached)
                          : '${strings.t(L.remainingCount)} '
                                '${Numerals.of(Money(goal.remaining, goal.currency).format(), isArabic: strings.isArabic)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: goal.reached
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => deposit(context, ref, goal),
                    child: Text(strings.t(L.addToGoal)),
                  ),
                  IconButton(
                    tooltip: strings.t(L.delete),
                    onPressed: () async {
                      if (!await confirmDelete(context, what: goal.name)) return;
                      await ref
                          .read(financeExtrasRepositoryProvider)
                          .deleteGoal(goal.id);
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Recurring rules and the button that records what is due.
class RecurringTab extends ConsumerWidget {
  const RecurringTab({super.key});

  Future<void> addRule(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final currency = ref.read(currencyProvider);
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    if (accounts.isEmpty) {
      showToast(context, strings.t(L.required));
      return;
    }
    final payee = TextEditingController();
    final amount = TextEditingController();
    var accountId = accounts.first.id;
    var type = TxnType.expense;
    var frequency = RecurrenceFrequency.monthly;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(strings.t(L.recurringEntry)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: payee,
                  decoration: InputDecoration(labelText: strings.t(L.payee)),
                ),
                const SizedBox(height: Space.m),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: strings.t(L.amount)),
                ),
                const SizedBox(height: Space.m),
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: InputDecoration(labelText: strings.t(L.account)),
                  items: [
                    for (final account in accounts)
                      DropdownMenuItem(
                        value: account.id,
                        child: Text(account.name),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => accountId = value);
                  },
                ),
                const SizedBox(height: Space.m),
                AppSegmented<TxnType>(
                  segments: [
                    ButtonSegment(
                      value: TxnType.expense,
                      label: Text(strings.t(L.expense)),
                    ),
                    ButtonSegment(
                      value: TxnType.income,
                      label: Text(strings.t(L.income)),
                    ),
                  ],
                  selected: {type},
                  onSelectionChanged: (value) =>
                      setState(() => type = value.first),
                ),
                const SizedBox(height: Space.m),
                AppSegmented<RecurrenceFrequency>(
                  segments: [
                    ButtonSegment(
                      value: RecurrenceFrequency.weekly,
                      label: Text(strings.t('weekly')),
                    ),
                    ButtonSegment(
                      value: RecurrenceFrequency.monthly,
                      label: Text(strings.t('monthly')),
                    ),
                    ButtonSegment(
                      value: RecurrenceFrequency.yearly,
                      label: Text(strings.t('yearly')),
                    ),
                  ],
                  selected: {frequency},
                  onSelectionChanged: (value) =>
                      setState(() => frequency = value.first),
                ),
              ],
            ),
          ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t(L.cancel)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t(L.save)),
            ),
          ],
        ),
      ),
    );

    final minor = Money.tryParse(amount.text, currency)?.minor;
    if (saved != true) {
      releaseControllers([payee, amount]);
      return;
    }
    if (minor == null || minor <= 0) {
      if (context.mounted) showToast(context, strings.t(L.required));
      releaseControllers([payee, amount]);
      return;
    }

    final now = DateTime.now();
    await ref.read(financeExtrasRepositoryProvider).saveRecurring(
      RecurringRule(
        id: const Uuid().v4(),
        type: type.name,
        amountMinor: minor,
        currency: currency,
        accountId: accountId,
        payee: payee.text.trim().isEmpty ? null : payee.text.trim(),
        frequency: frequency,
        nextRunAt: now,
        dueDay: now.day,
        createdAt: now,
      ),
    );
    releaseControllers([payee, amount]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final rules =
        ref.watch(recurringRulesProvider).value ?? const <RecurringRule>[];

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.t(L.recurringNote),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: Space.s),
            FilledButton.tonal(
              onPressed: () async {
                final created = await ref
                    .read(financeExtrasRepositoryProvider)
                    .runDueRecurring(DateTime.now());
                if (!context.mounted) return;
                showToast(
                  context,
                  created == 0
                      ? strings.t(L.nothingDue)
                      : '${strings.t(L.runDue)} · $created',
                );
                ref.invalidate(monthTransactionsProvider);
              },
              child: Text(strings.t(L.runDue)),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        Expanded(
          child: rules.isEmpty
              ? Center(
                  child: Text(
                    strings.t(L.emptyRecurring),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom + 96,
                  ),
                  itemCount: rules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                  itemBuilder: (context, index) {
                    final rule = rules[index];
                    // A paused rule stays in the list, greyed out and labelled,
                    // so the switch reads as a pause instead of a broken entry.
                    final dim = rule.active ? 1.0 : 0.55;
                    return SectionCard(
                      padding: const EdgeInsets.all(Space.m),
                      child: Row(
                        children: [
                          Opacity(
                            opacity: dim,
                            child: Icon(
                              Icons.repeat,
                              size: 20,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        rule.payee?.isNotEmpty == true
                                            ? rule.payee!
                                            : strings.t(L.recurringEntry),
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: rule.active
                                                  ? null
                                                  : theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                    if (!rule.active) ...[
                                      const SizedBox(width: Space.xs),
                                      _PausedChip(
                                        label: strings.t(L.recurringPaused),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  // The rule's own currency: a rule written in
                                  // dollars showed the app's currency symbol
                                  // once the user changed the setting.
                                  '${Numerals.of(Money(rule.amountMinor, rule.currency).format(), isArabic: strings.isArabic)}'
                                  ' · ${Dates.fullDate(rule.nextRunAt, 'ar')}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: rule.active,
                            onChanged: (value) => ref
                                .read(financeExtrasRepositoryProvider)
                                .setRecurringActive(rule.id, value),
                          ),
                          IconButton(
                            tooltip: strings.t(L.delete),
                            onPressed: () async {
                              final what = rule.payee ??
                                  strings.t(L.recurringTab);
                              if (!await confirmDelete(context, what: what)) {
                                return;
                              }
                              await ref
                                  .read(financeExtrasRepositoryProvider)
                                  .deleteRecurring(rule.id);
                            },
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The small grey label that marks a paused recurring rule.
class _PausedChip extends StatelessWidget {
  const _PausedChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.6),
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: 10,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
