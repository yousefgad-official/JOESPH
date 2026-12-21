import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/category_labels.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import 'categories_page.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_button.dart';
import '../../design/app_card.dart';
import '../../design/app_charts.dart';
import '../../design/app_list_tile.dart';
import '../../design/app_progress.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_states.dart';
import '../../domain/models/account.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/txn.dart';
import '../finance/account_editor_page.dart';
import '../finance/budget_editor_page.dart';
import '../finance/budgets_tab.dart';
import '../finance/reports_tab.dart';
import '../finance/transactions_tab.dart';
import '../finance/transaction_editor_page.dart';

/// The finance screen: what you have, where it went, and what is left.
class FinancePage extends ConsumerStatefulWidget {
  const FinancePage({super.key, this.onOpenMore});

  final VoidCallback? onOpenMore;

  @override
  ConsumerState<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends ConsumerState<FinancePage> {
  bool _hidden = false;

  /// Opens one of the finance tabs as a page of its own. Both were written
  /// for a screen nothing reached, so the "see all" labels had nothing to
  /// point at; a page gives them a door without rebuilding the tab.
  void _openTab(BuildContext context, String title, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.l),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final locale = s.locale.languageCode;

    final now = ref.watch(todayProvider);
    final month = ref.watch(monthProvider);
    final currency = ref.watch(currencyProvider);
    final totals = ref.watch(monthTotalsProvider);
    final balance = ref.watch(totalBalanceProvider);
    final spend = ref.watch(categorySpendProvider);
    final budgets = ref.watch(budgetProgressProvider);
    final recent = ref.watch(recentTransactionsProvider).value ?? const <Txn>[];
    final categories = ref.watch(categoriesByIdProvider);
    final trend = ref.watch(trendProvider).value ?? const <MonthlyTotals>[];
    final accounts =
        ref.watch(accountBalancesProvider).value ?? const <AccountBalance>[];

    String money(int minor) => _hidden
        ? '••••'
        : Numerals.of(
            Money(minor, currency).format(languageCode: s.locale.languageCode),
            isArabic: ar,
          );

    // One list feeds the donut and the legend, so every slice has exactly one
    // legend row and the rows add up to the month's total. Whatever does not
    // fit in the first four rows is folded into one "other" slice instead of
    // disappearing from the screen.
    final slices = <({String label, int minor, Color color})>[
      for (var i = 0; i < spend.length && i < 4; i++)
        (
          label: spend[i].label.isEmpty
              ? s.t(S.finOther)
              : categoryLabel(
                  id: spend[i].categoryId,
                  storedName: spend[i].label,
                  strings: s,
                ),
          minor: spend[i].totalMinor,
          color: c.chartPalette[i % c.chartPalette.length],
        ),
    ];
    if (spend.length > 4) {
      final rest = spend
          .skip(4)
          .fold<int>(0, (sum, item) => sum + item.totalMinor);
      slices.add((label: s.t(S.finOther), minor: rest, color: c.textTertiary));
    }

    return AppPage(
      header: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t(S.finTitle), style: text.headlineMedium),
                // The month used to sit here as grey text as well as in the
                // strip below: the same fact twice on one screen, and only one
                // of the two can be changed. The strip owns it now.
              ],
            ),
          ),
          if (widget.onOpenMore != null) ...[
            AppIconButton(
              icon: Icons.grid_view_rounded,
              tone: AppIconButtonTone.surface,
              tooltip: s.t(S.moreTitle),
              onPressed: widget.onOpenMore,
            ),
            const SizedBox(width: Space.s),
          ],
          AppIconButton(
            // The monthly report and its exports were written and had no
            // door: nothing in the app opened this screen.
            icon: Icons.insights_outlined,
            tone: AppIconButtonTone.surface,
            tooltip: s.t(L.reports),
            onPressed: () =>
                _openTab(context, s.t(L.reports), const ReportsTab()),
          ),
          const SizedBox(width: Space.s),
          AppIconButton(
            icon: Icons.add_rounded,
            tone: AppIconButtonTone.brand,
            tooltip: s.t(S.finNewTxn),
            onPressed: () => _openEditor(context),
          ),
        ],
      ),
      children: [
        // Which month the figures below belong to. Without it the screen could
        // only ever show this month, and a past month's numbers had no way in.
        _MonthSelector(
          month: month,
          isCurrent: month.year == now.year && month.month == now.month,
          locale: locale,
          isRtl: ar,
          onShift: (delta) => ref.read(monthProvider.notifier).shift(delta),
          onToday: () => ref.read(monthProvider.notifier).reset(),
        ),
        const SizedBox(height: Space.m),
        _BalanceCard(
          balance: balance,
          income: totals.incomeMinor,
          expense: totals.expenseMinor,
          hidden: _hidden,
          currency: currency,
          onToggleHidden: () => setState(() => _hidden = !_hidden),
        ),
        const SizedBox(height: Space.xxl),
        // An account is what every transaction is filed under, so it is asked
        // for before anything else on this screen. Without this block a fresh
        // install had no way to make one: the editor refuses a transaction
        // with no account, and the only screen that could create one was not
        // reachable from anywhere.
        AppSectionHeader(
          title: s.t(S.finAccounts),
          actionLabel: s.t(L.addAccount),
          onAction: () => openAccountEditor(context),
        ),
        const SizedBox(height: Space.m),
        if (accounts.isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: s.t(L.noAccounts),
              message: s.t(L.noAccountsHint),
              compact: true,
              actionLabel: s.t(L.addAccount),
              onAction: () => openAccountEditor(context),
            ),
          )
        else
          AppCard(
            child: Column(
              children: [
                for (final item in accounts)
                  AppListTile(
                    title: item.account.name,
                    subtitle: item.account.archived ? s.t(L.archived) : null,
                    trailing: Text(
                      money(item.balanceMinor),
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () =>
                        openAccountEditor(context, existing: item.account),
                  ),
              ],
            ),
          ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.finByCategory),
          subtitle: spend.isEmpty ? null : s.t(S.finMonthSpent),
        ),
        const SizedBox(height: Space.m),
        if (spend.isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: s.t(S.finNoTxn),
              message: s.t(S.finNoTxnBody),
              compact: true,
              actionLabel: s.t(S.finNewTxn),
              onAction: () => _openEditor(context),
            ),
          )
        else
          AppCard(
            child: Row(
              children: [
                AppDonut(
                  size: 120,
                  stroke: 16,
                  segments: [
                    for (final slice in slices)
                      AppDonutSegment(
                        value: slice.minor.toDouble(),
                        color: slice.color,
                      ),
                  ],
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // The centre states the amount the slices add up to, not
                      // how many categories there are: a number with no unit
                      // reads as a mystery.
                      Text(
                        Numerals.of(
                          Money(
                            slices.fold<int>(
                              0,
                              (sum, item) => sum + item.minor,
                            ),
                            currency,
                          ).format(
                            withSymbol: false,
                            languageCode: s.locale.languageCode,
                          ),
                          isArabic: ar,
                        ),
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        s.t(S.finByCategory).split(' ').first,
                        style: text.labelSmall?.copyWith(
                          color: c.textTertiary,
                          letterSpacing: 0,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Column(
                    children: [
                      for (final slice in slices)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: slice.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: Space.s),
                              Expanded(
                                child: Text(
                                  slice.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall,
                                ),
                              ),
                              const SizedBox(width: Space.s),
                              Text(
                                money(slice.minor),
                                style: text.labelSmall?.copyWith(
                                  color: c.textSecondary,
                                  letterSpacing: 0,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (trend.length > 1) ...[
          const SizedBox(height: Space.xxl),
          AppSectionHeader(
            title: Numerals.of(s.t(S.finTrend), isArabic: s.isArabic),
          ),
          const SizedBox(height: Space.m),
          AppCard(
            child: AppLineChart(
              values: [
                for (final month in trend) month.expenseMinor.toDouble(),
              ],
              labels: [
                for (final month in trend)
                  Dates.monthShort(
                    DateTime.parse('${month.periodKey}-01'),
                    locale,
                  ),
              ],
              height: 110,
              tone: AppProgressTone.accent,
            ),
          ),
        ],
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.categoriesTitle),
          actionLabel: s.t(S.categoriesOpen),
          // A category could only be picked, never written. This is the door
          // to the screen that adds, renames and removes them.
          onAction: () => CategoriesPage.open(context),
        ),
        const SizedBox(height: Space.m),
        AppCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.category_outlined),
            title: Text(s.t(S.categoriesTitle)),
            subtitle: Text(s.t(S.categoryManageBody)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => CategoriesPage.open(context),
          ),
        ),
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.finBudgets),
          actionLabel: budgets.isEmpty ? null : s.t(S.dashSeeAll),
          // The label looked like a link and did nothing. It opens the budget
          // tab, which is also the only place a budget can be edited.
          onAction: () =>
              _openTab(context, s.t(S.finBudgets), const BudgetsTab()),
        ),
        const SizedBox(height: Space.m),
        if (budgets.isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.savings_outlined,
              title: s.t(S.finNoBudget),
              message: s.t(S.finNoBudgetBody),
              compact: true,
            ),
          )
        else
          for (final item in budgets.take(3)) ...[
            _BudgetRow(
              item: item,
              currency: currency,
              hidden: _hidden,
              // Tapping the row is how a budget that already exists gets
              // edited; the editor was reachable only from the dead tab.
              onTap: () => openBudgetEditor(context, existing: item.budget),
            ),
            const SizedBox(height: Space.s),
          ],
        const SizedBox(height: Space.xxl),
        AppSectionHeader(
          title: s.t(S.finRecent),
          actionLabel: recent.isEmpty ? null : s.t(S.dashSeeAll),
          // Same label, same problem: it now opens the month's movements,
          // which is the only place the month can be changed.
          onAction: () =>
              _openTab(context, s.t(S.finRecent), const TransactionsTab()),
        ),
        const SizedBox(height: Space.m),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: recent.isEmpty
              ? AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: s.t(S.finNoTxn),
                  message: s.t(S.finNoTxnBody),
                  compact: true,
                )
              : Column(
                  children: [
                    for (var i = 0; i < recent.length; i++) ...[
                      if (i > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.l,
                          ),
                          child: Divider(color: c.divider, height: 1),
                        ),
                      _TxnRow(
                        txn: recent[i],
                        label:
                            recent[i].payee ??
                            categories[recent[i].categoryId]?.name ??
                            s.t(S.finNoTxn),
                        currency: currency,
                        hidden: _hidden,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                TransactionEditorPage(existing: recent[i]),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: Space.l),
        AppButton(
          label: s.t(S.finNewTxn),
          icon: Icons.add_rounded,
          expanded: true,
          variant: AppButtonVariant.secondary,
          onPressed: () => _openEditor(context),
        ),
      ],
    );
  }

  void _openEditor(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const TransactionEditorPage(initialType: TxnType.expense),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.income,
    required this.expense,
    required this.hidden,
    required this.currency,
    required this.onToggleHidden,
  });

  final int balance;
  final int income;
  final int expense;
  final bool hidden;
  final String currency;
  final VoidCallback onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final onCard = c.isDark ? c.textPrimary : brandWhite;
    final muted = c.isDark
        ? c.textSecondary
        : brandWhite.withValues(alpha: 0.7);

    return AppCard(
      tone: AppCardTone.navy,
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // The label takes the width the eye button leaves instead of
              // sitting beside a Spacer: at text size 1.8 the label plus the
              // button came to 328.7 against 319 available, and the row
              // overflowed by 9.7 pixels.
              Expanded(
                child: Text(
                  s.t(S.finTotalBalance),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(color: muted),
                ),
              ),
              AppIconButton(
                icon: hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                tone: AppIconButtonTone.plain,
                // The card is navy in both themes, so the button takes the
                // card's ink: the theme's text ink was navy on navy.
                ink: onCard,
                tooltip: s.t(hidden ? S.finShow : S.finHide),
                onPressed: onToggleHidden,
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(
            hidden
                ? '••••••'
                : Numerals.of(
                    Money(
                      balance,
                      currency,
                    ).format(languageCode: s.locale.languageCode),
                    isArabic: ar,
                  ),
            style: text.displayMedium?.copyWith(
              color: onCard,
              fontSize: 30,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              _FlowChip(
                icon: Icons.south_west_rounded,
                label: s.t(S.finIncome),
                value: hidden
                    ? '••••'
                    : Numerals.of(
                        Money(
                          income,
                          currency,
                        ).format(languageCode: s.locale.languageCode),
                        isArabic: ar,
                      ),
                tone: c.flowSuccess,
              ),
              const SizedBox(width: Space.m),
              _FlowChip(
                icon: Icons.north_east_rounded,
                label: s.t(S.finExpense),
                value: hidden
                    ? '••••'
                    : Numerals.of(
                        Money(
                          expense,
                          currency,
                        ).format(languageCode: s.locale.languageCode),
                        isArabic: ar,
                      ),
                tone: c.flowAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// The card's own ink: white on navy, so it does not depend on the theme.
const Color brandWhite = Color(0xFFFFFFFF);

class _FlowChip extends StatelessWidget {
  const _FlowChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.s,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: tone),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: text.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.65),
                      letterSpacing: 0,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(
                      color: Colors.white,
                      letterSpacing: 0,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.item,
    required this.currency,
    required this.hidden,
    required this.onTap,
  });

  final BudgetProgress item;
  final String currency;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final over = item.isOverBudget;
    return AppCard(
      padding: const EdgeInsets.all(Space.l),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.categoryLabel ?? s.t(S.finBudgetTitle),
                  style: text.titleSmall,
                ),
              ),
              Text(
                hidden
                    ? '••••'
                    : Numerals.of(
                        Money(
                          item.remainingMinor.abs(),
                          currency,
                        ).format(languageCode: s.locale.languageCode),
                        isArabic: ar,
                      ),
                style: text.labelMedium?.copyWith(
                  color: over ? c.danger : c.textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          AppProgressBar(
            value: item.ratio,
            height: 8,
            tone: over
                ? AppProgressTone.danger
                : item.ratio > 0.85
                ? AppProgressTone.warning
                : AppProgressTone.brand,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                s.t(over ? S.finOver : S.finLeft),
                style: text.labelSmall?.copyWith(
                  color: over ? c.danger : c.textTertiary,
                  letterSpacing: 0,
                ),
              ),
              const Spacer(),
              Text(
                Numerals.of('${item.percent}%', isArabic: ar),
                style: text.labelSmall?.copyWith(
                  color: c.textSecondary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  const _TxnRow({
    required this.txn,
    required this.label,
    required this.currency,
    required this.hidden,
    required this.onTap,
  });

  final Txn txn;
  final String label;
  final String currency;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final income = txn.type == TxnType.income;

    return AppListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: income ? c.successSoft : c.accentSoft,
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: Icon(
          income ? Icons.south_west_rounded : Icons.north_east_rounded,
          size: 18,
          color: income ? c.success : c.accent,
        ),
      ),
      title: label,
      subtitle: Numerals.of(
        Dates.dayMonth(txn.occurredAt, s.locale.languageCode),
        isArabic: ar,
      ),
      trailing: Text(
        hidden
            ? '••••'
            : Numerals.of(
                Money(
                  income ? txn.amountMinor : -txn.amountMinor,
                  currency,
                ).format(signed: true),
                isArabic: ar,
              ),
        style: text.labelMedium?.copyWith(
          color: income ? c.success : c.textPrimary,
          letterSpacing: 0,
        ),
      ),
      onTap: onTap,
    );
  }
}

/// The month strip above the balance: back, the month, forward, and a way
/// home when the user has walked into a past month.
class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.isCurrent,
    required this.locale,
    required this.isRtl,
    required this.onShift,
    required this.onToday,
  });

  final DateTime month;
  final bool isCurrent;
  final String locale;
  final bool isRtl;
  final ValueChanged<int> onShift;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    // The strip lays itself out in a known direction rather than inheriting
    // one: the arrows and their order have to agree, and a mismatch between
    // the ambient direction and the icons is exactly what made them disagree.
    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Row(
        children: [
          IconButton(
            tooltip: s.t('back'),
            onPressed: () => onShift(-1),
            // Direction-agnostic on purpose: the row is laid out in the
            // text direction and Flutter mirrors the chevron with it, so a
            // second swap here would cancel the mirroring and point the
            // arrows the wrong way.
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Dates.monthYear(month, locale),
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  // A past month says so in words, not only in a different
                  // number: the way back appears the moment the user leaves
                  // this month, and the label names it.
                  if (!isCurrent)
                    Text(
                      s.t(L.pastMonth),
                      style: text.labelSmall?.copyWith(color: c.textTertiary),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: s.t(L.next),
            onPressed: () => onShift(1),
            icon: const Icon(Icons.chevron_right),
          ),
          if (!isCurrent)
            TextButton.icon(
              onPressed: onToday,
              icon: const Icon(Icons.history, size: 18),
              label: Text(s.t(L.thisMonth)),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}
