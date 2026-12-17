import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../core/brand/brand.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/txn.dart';
import '../common/money_text.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import '../common/stat_tile.dart';
import '../common/transaction_tile.dart';
import '../finance/budget_editor_page.dart';
import '../finance/transaction_editor_page.dart';
import '../finance/widgets/category_pie_chart.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.onNavigate});

  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final totals = ref.watch(monthTotalsProvider);
    final totalBalance = ref.watch(totalBalanceProvider);
    final budget = ref.watch(overallBudgetProvider);
    final spend = ref.watch(categorySpendProvider).value ?? const [];
    final recent = ref.watch(recentTransactionsProvider).value ?? const [];
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesByIdProvider);
    final now = ref.watch(todayProvider);
    final locale = strings.locale.languageCode;
    final netWorth = ref.watch(netWorthProvider).value;

    return PageScaffold(
      title: _greetingKey(now, strings),
      subtitle:
          '${Dates.fullDate(now, locale)} • ${strings.t('homeSubtitle')}',
      actions: [
        IconButton(
          tooltip: strings.t('settings'),
          onPressed: () => onNavigate(AppSection.settings),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
      child: ListView(
        // Room at the end of the list so a confirmation pill never lands on a card.
        padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Four across on a wide desktop, two on a phone: never one per
              // row, which pushes everything else below the fold.
              final columns = constraints.maxWidth >= 1040
                  ? 4
                  : (constraints.maxWidth >= 300 ? 2 : 1);
              final width =
                  (constraints.maxWidth - (columns - 1) * Space.m) / columns;
              final dense = constraints.maxWidth < 600;
              return Wrap(
                spacing: Space.m,
                runSpacing: Space.m,
                children: [
                  SizedBox(
                    width: width,
                    child: StatTile(
                      dense: dense,
                      label: strings.t('totalBalance'),
                      icon: Icons.account_balance_wallet_outlined,
                      value: MoneyText(
                        minor: totalBalance,
                        currency: currency,
                        style: theme.textTheme.titleLarge,
                      ),
                      footnote: '${accounts.length} ${strings.t('accounts')}',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: StatTile(
                      dense: dense,
                      label: strings.t('monthIncome'),
                      icon: Icons.south_west,
                      accent: context.colors.success,
                      value: MoneyText(
                        minor: totals.incomeMinor,
                        currency: currency,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: StatTile(
                      dense: dense,
                      label: strings.t('monthExpense'),
                      icon: Icons.north_east,
                      accent: context.colors.danger,
                      value: MoneyText(
                        minor: totals.expenseMinor,
                        currency: currency,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: StatTile(
                      dense: dense,
                      label: budget == null
                          ? strings.t('budgetRemaining')
                          : (budget.isOverBudget
                                ? strings.t('budgetOver')
                                : strings.t('budgetRemaining')),
                      icon: Icons.pie_chart_outline,
                      accent: budget == null
                          ? theme.colorScheme.onSurfaceVariant
                          : (budget.isOverBudget
                                ? context.colors.danger
                                : context.colors.success),
                      value: budget == null
                          ? Text('—', style: theme.textTheme.titleLarge)
                          : MoneyText(
                              minor: budget.remainingMinor,
                              currency: currency,
                              style: theme.textTheme.titleLarge,
                            ),
                      footnote: budget == null
                          ? strings.t('noBudgets')
                          : '${budget.percent}% ${strings.t('spent')}',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: Space.l),
          SectionCard(
            title: strings.t(L.netWorth),
            trailing: Icon(
              Icons.account_balance_outlined,
              size: 18,
              color: theme.colorScheme.secondary,
            ),
            child: Row(
              children: [
                Expanded(
                  child: MoneyText(
                    minor: netWorth?.totalMinor ?? 0,
                    currency: currency,
                    signed: true,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _NetWorthLine(
                      label: strings.t(L.netWorthAssets),
                      value: netWorth?.assetsMinor ?? 0,
                      currency: currency,
                    ),
                    _NetWorthLine(
                      label: strings.t(L.netWorthSavings),
                      value: netWorth?.savingsMinor ?? 0,
                      currency: currency,
                    ),
                    _NetWorthLine(
                      label: strings.t(L.netWorthLiabilities),
                      value: -(netWorth?.liabilitiesMinor ?? 0),
                      currency: currency,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          SectionCard(
            title: strings.t('quickActions'),
            child: Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                _QuickAction(
                  icon: Icons.remove_circle_outline,
                  label: strings.t('addExpense'),
                  onTap: () => openTransactionEditor(
                    context,
                    initialType: TxnType.expense,
                  ),
                ),
                _QuickAction(
                  icon: Icons.add_circle_outline,
                  label: strings.t('addIncome'),
                  onTap: () => openTransactionEditor(
                    context,
                    initialType: TxnType.income,
                  ),
                ),
                _QuickAction(
                  icon: Icons.swap_horiz,
                  label: strings.t('transfer'),
                  onTap: () => openTransactionEditor(
                    context,
                    initialType: TxnType.transfer,
                  ),
                ),
                _QuickAction(
                  icon: Icons.track_changes,
                  label: strings.t('addBudget'),
                  onTap: () => openBudgetEditor(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final chart = SectionCard(
                title: strings.t('expensesByCategory'),
                trailing: Text(
                  strings.t('thisMonth'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                child: spend.isEmpty
                    ? SizedBox(
                        height: 150,
                        child: EmptyState(
                          icon: Icons.pie_chart_outline,
                          title: strings.t('noDataYet'),
                          body: strings.t('noTransactionsHint'),
                        ),
                      )
                    : CategoryPieChart(spend: spend, currency: currency),
              );
              final transactions = SectionCard(
                title: strings.t('recentTransactions'),
                trailing: TextButton(
                  onPressed: () => onNavigate(AppSection.finance),
                  child: Text(strings.t('viewAll')),
                ),
                child: recent.isEmpty
                    ? SizedBox(
                        height: 150,
                        child: EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: strings.t('noTransactionsYet'),
                          body: strings.t('noTransactionsHint'),
                          action: FilledButton.icon(
                            onPressed: () => openTransactionEditor(
                              context,
                              initialType: TxnType.expense,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(strings.t('addExpense')),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (final txn in recent)
                            TransactionTile(
                              txn: txn,
                              category: txn.categoryId == null
                                  ? null
                                  : categories[txn.categoryId],
                              account: accounts
                                  .where((a) => a.id == txn.accountId)
                                  .firstOrNull,
                              currency: currency,
                              onTap: () =>
                                  openTransactionEditor(context, existing: txn),
                            ),
                        ],
                      ),
              );
              if (!wide) {
                return Column(
                  children: [
                    chart,
                    const SizedBox(height: Space.l),
                    transactions,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: chart),
                  const SizedBox(width: Space.l),
                  Expanded(child: transactions),
                ],
              );
            },
          ),
          const SizedBox(height: Space.l),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  strings.t('privacyNote'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(
            '${Brand.name} v${Brand.appVersion}',
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  String _greetingKey(DateTime now, AppStrings strings) {
    if (now.hour < 12) return strings.t('greetingMorning');
    if (now.hour < 17) return strings.t('greetingAfternoon');
    return strings.t('greetingEvening');
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.secondary.withValues(alpha: 0.10),
      borderRadius: Radii.cardBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.cardBorder,
        child: Container(
          constraints: const BoxConstraints(minWidth: 116, minHeight: 64),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 21, color: theme.colorScheme.secondary),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NetWorthLine extends StatelessWidget {
  const _NetWorthLine({
    required this.label,
    required this.value,
    required this.currency,
  });

  final String label;
  final int value;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          MoneyText(
            minor: value,
            currency: currency,
            signed: true,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
