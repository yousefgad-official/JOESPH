import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/app_settings.dart';
import '../../app/sections.dart';
import '../../core/brand/brand.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/format/numerals.dart';
import '../../core/format/plural.dart';
import '../../core/format/money.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../design/app_button.dart';
import '../../design/app_card.dart';
import '../../design/app_progress.dart';
import '../../design/app_stat.dart';
import '../../domain/models/calendar_event.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/dashboard_layout.dart';
import '../../domain/models/txn.dart';
import '../../domain/models/adhkar.dart';
import '../../domain/repositories/worship_repository.dart';
import '../common/brand_mark.dart';
import '../worship/adhkar_library.dart';
import '../common/money_text.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import '../common/stat_tile.dart';
import '../common/transaction_tile.dart';
import '../finance/budget_editor_page.dart';
import '../finance/extras_tabs.dart';
import '../finance/transaction_editor_page.dart';
import '../finance/widgets/category_pie_chart.dart';
import '../notes/note_editor_page.dart';

/// The home screen: a greeting, the quick actions, and then whatever cards the
/// user kept and put in their own order.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.onNavigate});

  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final layout =
        ref.watch(dashboardLayoutProvider).value ?? DashboardLayout.defaults;
    final now = ref.watch(todayProvider);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final locale = strings.locale.languageCode;

    // The progress card at the top of the home screen, from the same rows the
    // cards below it read: what was planned today, what got done, and the
    // habits that are still standing.
    final tasks = ref.watch(boardTasksProvider).value ?? const <TaskItem>[];
    final events =
        ref.watch(todayEventsProvider).value ?? const <CalendarEvent>[];
    final habits = ref.watch(habitSummariesProvider);
    final openToday = tasks
        .where(
          (t) =>
              !t.isDone &&
              (t.isDueOn(now) || t.isOverdue(now) || t.dueAt == null),
        )
        .toList();
    final doneToday = tasks.where((t) {
      if (!t.isDone || t.completedAt == null) return false;
      final done = t.completedAt!;
      return done.year == now.year &&
          done.month == now.month &&
          done.day == now.day;
    }).toList();
    final planned = openToday.length + doneToday.length;
    final progress = planned == 0 ? 0.0 : doneToday.length / planned;
    final habitsDone = habits.where((h) => h.doneToday).length;
    final streak = habits.isEmpty
        ? 0
        : habits.map((h) => h.streak).reduce((a, b) => a > b ? a : b);
    final money = ref.watch(currencyProvider);
    final balanceMinor = ref.watch(totalBalanceProvider);
    final monthSpentMinor = ref.watch(monthTotalsProvider).expenseMinor;
    final colors = context.colors;

    // The system text size, as a factor. Linear scalers answer exactly; a
    // non-linear one (Android 14 and later) is measured on a 1-point font,
    // which is close enough to place the boundary at 1.5.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackedStats = textScale >= 1.5;

    final balanceTile = AppStatTile(
      label: strings.t(S.dashBalance),
      value: Numerals.of(
        Money(balanceMinor, money).format(languageCode: locale),
        isArabic: strings.isArabic,
      ),
      caption: strings.t(S.dashBalanceOpening),
      icon: Icons.account_balance_wallet_outlined,
      tone: colors.brand,
      valueMinScale: stackedStats ? 0.85 : 1.0,
      onTap: () => onNavigate(AppSection.finance),
    );
    final spentTile = AppStatTile(
      label: strings.t(S.dashSpent),
      value: Numerals.of(
        Money(monthSpentMinor, money).format(languageCode: locale),
        isArabic: strings.isArabic,
      ),
      caption: Dates.monthShort(now, locale),
      icon: Icons.south_west_rounded,
      tone: colors.accent,
      valueMinScale: stackedStats ? 0.85 : 1.0,
      onTap: () => onNavigate(AppSection.finance),
    );

    return PageScaffold(
      leading: const BrandLogo(size: 40),
      title: _greeting(now, strings, settings.userName),
      subtitle:
          '${Numerals.of(Dates.fullDate(now, locale), isArabic: strings.isArabic)}'
          ' • ${strings.t('homeSubtitle')}',
      actionsBesideTitle: true,
      actions: [
        // The QR scanner, where the header's grid-shaped button used to be the
        // only thing that looked like one: tapping it opened the card layout
        // sheet instead, which is the opposite of what a scanner icon promises.
        IconButton(
          tooltip: strings.t(L.qr),
          onPressed: () => onNavigate(AppSection.qr),
          icon: const Icon(Icons.qr_code_scanner_outlined),
        ),
        // Only the scanner here. The grid and the gear that used to sit beside
        // it repeated what the bottom bar already offers (the tools sheet holds
        // every section, settings included), and three icons in a header read
        // as three equal choices when one of them was the only one that acted
        // on this screen.
      ],
      child: ListView(
        // Room at the end of the list so a confirmation pill never lands on a card.
        padding: const EdgeInsets.only(bottom: Space.xxl + Space.xl),
        children: [
          // A greeting with no name in it is not the greeting the owner asked
          // for, so while the name is missing the screen asks for it here
          // instead of quietly leaving it out.
          if (settings.userName.trim().isEmpty) ...[
            _NamePrompt(settings: settings),
            const SizedBox(height: Space.m),
          ],
          // Search moved off the bottom bar and onto the screen it searches
          // from: the field is the way in, and it opens the same search.
          _SearchBar(onTap: () => onNavigate(AppSection.search)),
          const SizedBox(height: Space.s),
          // One press from the home screen to a blank note: the thought is
          // written where it happened, not three taps away.
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const NoteEditorPage()),
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: Text(strings.t(L.quickNote)),
            ),
          ),
          const SizedBox(height: Space.m),
          _ProgressCard(
            progress: progress,
            done: doneToday.length,
            planned: planned,
            events: events.length,
            habitsDone: habitsDone,
            habitsTotal: habits.length,
            streak: streak,
          ),
          const SizedBox(height: Space.m),
          // Two cards side by side hold an amount in half a screen, and at a
          // large text size the amount was drawn at 0.55 of its normal size to
          // fit - a smaller number than the one the user turned the text size
          // up to escape. From 1.5 they stack, each on the full width, and the
          // value stops shrinking at 0.85 of the requested size.
          if (stackedStats)
            Column(
              children: [
                balanceTile,
                const SizedBox(height: Space.s),
                spentTile,
              ],
            )
          else
            Row(
              children: [
                Expanded(child: balanceTile),
                const SizedBox(width: Space.s),
                Expanded(child: spentTile),
              ],
            ),
          const SizedBox(height: Space.l),
          _quickActions(context),
          const SizedBox(height: Space.l),
          for (final card in layout.visible) ...[
            _card(context, ref, card, onNavigate),
            const SizedBox(height: Space.l),
          ],
          _AssistantCard(onNavigate: onNavigate),
          const SizedBox(height: Space.l),
          Text(
            Brand.name,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    WidgetRef ref,
    DashboardWidget card,
    ValueChanged<AppSection> onNavigate,
  ) {
    return switch (card) {
      DashboardWidget.balance => _balanceCard(context, ref),
      DashboardWidget.monthFlow => _monthFlowCard(context, ref),
      DashboardWidget.budgetLeft => _categoryChartCard(context, ref),
      DashboardWidget.recentTransactions => _recentCard(
        context,
        ref,
        onNavigate,
      ),
      DashboardWidget.tasksToday => _tasksCard(context, ref, onNavigate),
      DashboardWidget.calendarToday => _calendarCard(context, ref, onNavigate),
      DashboardWidget.upcomingBills => _billsCard(context, ref, onNavigate),
      DashboardWidget.debts => _debtsCard(context, ref, onNavigate),
      DashboardWidget.goals => _goalsCard(context, ref, onNavigate),
      DashboardWidget.medications => _medicationsCard(context, ref, onNavigate),
      DashboardWidget.adhkar => _adhkarCard(context, ref, onNavigate),
      DashboardWidget.habits => _habitsCard(context, ref, onNavigate),
      DashboardWidget.notes => _notesCard(context, ref, onNavigate),
      DashboardWidget.files => _filesCard(context, ref, onNavigate),
    };
  }

  /// The greeting follows the clock and, once the user has typed a name, calls
  /// them by it. Morning runs from five until noon, the afternoon until five,
  /// and the evening covers the rest of the day including the hours after
  /// midnight: the owner's screenshot showed «صباح الخير» at half past twelve
  /// at night, which is not what anyone says then. With no name the greeting
  /// stands alone rather than saying «يا».
  String _greeting(DateTime now, AppStrings strings, String name) {
    final hour = now.hour;
    final base = hour >= 5 && hour < 12
        ? strings.t('greetingMorning')
        : hour >= 12 && hour < 17
        ? strings.t('greetingAfternoon')
        : strings.t('greetingEvening');
    final trimmed = name.trim();
    if (trimmed.isEmpty) return base;
    return strings.isArabic ? '$base يا $trimmed' : '$base, $trimmed';
  }

  // ---------------------------------------------------------------------
  // Cards
  // ---------------------------------------------------------------------

  Widget _quickActions(BuildContext context) {
    final strings = context.strings;
    return SectionCard(
      title: strings.t('quickActions'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Four equal tiles in two columns: sized to their text they came out
          // uneven, which read as a broken grid.
          final tileWidth = (constraints.maxWidth - Space.s) / 2;
          return Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final action in _quickActionsOf(context))
                SizedBox(width: tileWidth, child: action),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _quickActionsOf(BuildContext context) {
    final strings = context.strings;
    return [
      _QuickAction(
        icon: Icons.remove_circle_outline,
        label: strings.t('addExpense'),
        onTap: () =>
            openTransactionEditor(context, initialType: TxnType.expense),
      ),
      _QuickAction(
        icon: Icons.add_circle_outline,
        label: strings.t('addIncome'),
        onTap: () =>
            openTransactionEditor(context, initialType: TxnType.income),
      ),
      _QuickAction(
        icon: Icons.swap_horiz,
        label: strings.t('transfer'),
        onTap: () =>
            openTransactionEditor(context, initialType: TxnType.transfer),
      ),
      _QuickAction(
        icon: Icons.track_changes,
        label: strings.t('addBudget'),
        onTap: () => openBudgetEditor(context),
      ),
    ];
  }

  /// The month at a glance. The balance and what was spent sit in the header
  /// pair above, so this card carries only what is not already on the screen:
  /// the month's income, what is left of the budget, and how many accounts the
  /// total is made of.
  Widget _balanceCard(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final totals = ref.watch(monthTotalsProvider);
    final budget = ref.watch(overallBudgetProvider);
    final accounts = ref.watch(accountsProvider).value ?? const [];

    final tiles = <Widget>[
      StatTile(
        dense: true,
        label: strings.t('monthIncome'),
        icon: Icons.south_west,
        accent: context.colors.success,
        value: MoneyText(
          minor: totals.incomeMinor,
          currency: currency,
          style: theme.textTheme.titleLarge,
        ),
        footnote: Plural.of(
          accounts.length,
          isArabic: strings.isArabic,
          one: strings.t(L.accountOne),
          two: strings.t(L.accountTwo),
          few: strings.t(L.accountFew),
          many: strings.t(L.accountMany),
        ),
      ),
      StatTile(
        dense: true,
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
            : '${Numerals.count(budget.percent, isArabic: strings.isArabic)}% '
                  '${strings.t('spent')}',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Two columns on a phone, four on a wide desktop, and every tile in a
        // row stretched to the tallest one: sized to their own text they came
        // out different heights and the grid looked broken.
        final columns = constraints.maxWidth >= 1040 ? 4 : 2;
        return Column(
          children: [
            for (var start = 0; start < tiles.length; start += columns)
              Padding(
                padding: EdgeInsets.only(
                  bottom: start + columns < tiles.length ? Space.m : 0,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (
                        var i = start;
                        i < start + columns && i < tiles.length;
                        i++
                      ) ...[
                        if (i > start) const SizedBox(width: Space.m),
                        Expanded(child: tiles[i]),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _monthFlowCard(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final netWorth = ref.watch(netWorthProvider);
    return SectionCard(
      title: strings.t(L.monthOverview),
      trailing: Icon(
        Icons.account_balance_outlined,
        size: 18,
        color: theme.colorScheme.secondary,
      ),
      child: Row(
        children: [
          Expanded(
            child: MoneyText(
              minor: netWorth.totalMinor,
              currency: currency,
              signed: true,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _NetWorthLine(
                label: strings.t(L.netWorthAssets),
                value: netWorth.assetsMinor,
                currency: currency,
              ),
              _NetWorthLine(
                label: strings.t(L.netWorthOwedToMe),
                value: netWorth.owedToMeMinor,
                currency: currency,
              ),
              _NetWorthLine(
                label: strings.t(L.netWorthSavings),
                value: netWorth.savingsMinor,
                currency: currency,
              ),
              _NetWorthLine(
                label: strings.t(L.netWorthLiabilities),
                value: -netWorth.liabilitiesMinor,
                currency: currency,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _categoryChartCard(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final spend = ref.watch(categorySpendProvider);
    return SectionCard(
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
  }

  Widget _recentCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final currency = ref.watch(currencyProvider);
    final recent = ref.watch(recentTransactionsProvider).value ?? const [];
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesByIdProvider);
    return SectionCard(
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
                    onTap: () => openTransactionEditor(context, existing: txn),
                  ),
              ],
            ),
    );
  }

  Widget _tasksCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final tasks = ref.watch(tasksProvider).value ?? const [];
    final due = [
      for (final task in tasks)
        if (!task.isDone && (task.isDueOn(today) || task.isOverdue(today)))
          task,
    ];
    return SectionCard(
      title: strings.t(L.dashTasksToday),
      trailing: TextButton(
        onPressed: () => onNavigate(AppSection.notes),
        child: Text(strings.t('viewAll')),
      ),
      child: due.isEmpty
          ? _EmptyLine(icon: Icons.task_alt, text: strings.t(L.dashNothingYet))
          : Column(
              children: [
                for (final task in due.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Icon(
                          task.isOverdue(today)
                              ? Icons.error_outline
                              : Icons.radio_button_unchecked,
                          size: 16,
                          color: task.isOverdue(today)
                              ? context.colors.danger
                              : theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            task.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _calendarCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    // Its own provider, not the month the calendar screen is browsing: after a
    // look at next month this card went empty.
    final events = ref.watch(todayEventsProvider).value ?? const [];
    final todays = [
      for (final event in events)
        if (event.startsAt.year == today.year &&
            event.startsAt.month == today.month &&
            event.startsAt.day == today.day)
          event,
    ];
    return SectionCard(
      title: strings.t(L.dashCalendarToday),
      trailing: TextButton(
        onPressed: () => onNavigate(AppSection.calendar),
        child: Text(strings.t('viewAll')),
      ),
      child: todays.isEmpty
          ? _EmptyLine(
              icon: Icons.event_available_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final event in todays.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Text(
                          event.allDay
                              ? strings.t(L.recurringEntry)
                              : Dates.time(
                                  event.startsAt,
                                  strings.locale.languageCode,
                                ),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            event.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  /// Opens one of the extra finance screens the dashboard summarises. The
  /// three cards below the fold used to send every "view all" to the finance
  /// screen, which never mentioned debts, goals or recurring rules: the tab
  /// that can edit them was written and unreachable.
  void _openExtras(BuildContext context, String title, Widget child) {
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

  Widget _billsCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final rules = ref.watch(recurringRulesProvider).value ?? const [];
    final active = [
      for (final rule in rules)
        if (rule.active) rule,
    ];
    return SectionCard(
      title: strings.t(L.dashUpcomingBills),
      trailing: TextButton(
        // The card lists what is coming and this opened the finance screen,
        // which had no mention of a recurring rule at all. It opens the one
        // screen that can add, edit and pause them.
        onPressed: () => _openExtras(
          context,
          strings.t(L.dashUpcomingBills),
          const RecurringTab(),
        ),
        child: Text(strings.t('viewAll')),
      ),
      child: active.isEmpty
          ? _EmptyLine(
              icon: Icons.event_repeat_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final rule in active.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            rule.payee ?? strings.t(L.recurringEntry),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        MoneyText(
                          minor: rule.amountMinor,
                          currency: currency,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _debtsCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final debts = [
      for (final debt in ref.watch(debtsProvider).value ?? const [])
        if (!debt.settled) debt,
    ];
    return SectionCard(
      title: strings.t(L.debtsTab),
      trailing: TextButton(
        onPressed: () =>
            _openExtras(context, strings.t(L.debtsTab), const DebtsTab()),
        child: Text(strings.t('viewAll')),
      ),
      child: debts.isEmpty
          ? _EmptyLine(
              icon: Icons.handshake_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final debt in debts.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            debt.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        MoneyText(
                          minor: debt.amountMinor,
                          currency: debt.currency,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _goalsCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final goals = ref.watch(savingsGoalsProvider).value ?? const [];
    return SectionCard(
      title: strings.t(L.goalsTab),
      trailing: TextButton(
        onPressed: () =>
            _openExtras(context, strings.t(L.goalsTab), const GoalsTab()),
        child: Text(strings.t('viewAll')),
      ),
      child: goals.isEmpty
          ? _EmptyLine(
              icon: Icons.flag_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final goal in goals.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                goal.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              '${Numerals.count(((goal.savedMinor / goal.targetMinor) * 100).clamp(0, 100).round(), isArabic: strings.isArabic)}%',
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: Radii.chipBorder,
                          child: LinearProgressIndicator(
                            value: goal.targetMinor <= 0
                                ? 0
                                : (goal.savedMinor / goal.targetMinor).clamp(
                                    0.0,
                                    1.0,
                                  ),
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _medicationsCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final today = ref.watch(medicationTodayProvider);
    return SectionCard(
      title: strings.t(L.medication),
      trailing: TextButton(
        onPressed: () => onNavigate(AppSection.health),
        child: Text(strings.t('viewAll')),
      ),
      child: today.isEmpty
          ? _EmptyLine(
              icon: Icons.medication_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final entry in today.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Icon(
                          entry.taken.length >= entry.medication.times.length
                              ? Icons.check_circle_outline
                              : Icons.schedule,
                          size: 16,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            entry.medication.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          '${entry.taken.length}/${entry.medication.times.length}',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _adhkarCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final counts = ref.watch(adhkarDayProvider).value ?? const <String, int>{};
    // How many of the day's adhkar are finished, not how many taps were made:
    // adding every count together produced one number that grew with each tap
    // and told the reader nothing.
    final library = ref.watch(adhkarLibraryProvider).value ?? const [];
    final items = [
      for (final chapter in library)
        if (chapter.isDaily) ...chapter.items,
    ];
    int doneCount(Dhikr item) {
      final morning = counts[WorshipRepository.sessionKey(item.id, 'am')] ?? 0;
      final evening = counts[WorshipRepository.sessionKey(item.id, 'pm')] ?? 0;
      final plain = counts[item.id] ?? 0;
      final best = [morning, evening, plain].reduce((a, b) => a > b ? a : b);
      return best >= item.repeat ? 1 : 0;
    }

    final done = items.fold<int>(0, (sum, item) => sum + doneCount(item));
    final total = items.length;
    return SectionCard(
      title: strings.t(L.dashAdhkarToday),
      trailing: TextButton(
        onPressed: () => onNavigate(AppSection.adhkar),
        child: Text(strings.t('viewAll')),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 18,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(width: Space.s),
          Text(
            '$done / $total',
            textDirection: TextDirection.ltr,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: Space.xs),
          Text(
            strings.t(L.adhkarTab),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _habitsCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final summaries = ref.watch(habitSummariesProvider);
    final done = [
      for (final s in summaries)
        if (s.doneToday) s,
    ];
    return SectionCard(
      title: strings.t(L.dashHabitsToday),
      trailing: TextButton(
        // Habits live in the tasks section; this opened the health screen.
        onPressed: () => onNavigate(AppSection.notes),
        child: Text(strings.t('viewAll')),
      ),
      child: summaries.isEmpty
          ? _EmptyLine(icon: Icons.repeat, text: strings.t(L.dashNothingYet))
          : Column(
              children: [
                for (final summary in summaries.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Icon(
                          summary.doneToday
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          size: 16,
                          color: summary.doneToday
                              ? context.colors.success
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            summary.habit.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          '${summary.streak}',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                if (summaries.isNotEmpty)
                  Text(
                    '${done.length}/${summaries.length}',
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _notesCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final notes = ref.watch(notesProvider).value ?? const [];
    return SectionCard(
      title: strings.t(L.dashNotesRecent),
      trailing: TextButton(
        onPressed: () => onNavigate(AppSection.notes),
        child: Text(strings.t('viewAll')),
      ),
      child: notes.isEmpty
          ? _EmptyLine(
              icon: Icons.sticky_note_2_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final note in notes.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sticky_note_2_outlined,
                          size: 16,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            note.title.isEmpty ? note.body : note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _filesCard(
    BuildContext context,
    WidgetRef ref,
    ValueChanged<AppSection> onNavigate,
  ) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final documents = ref.watch(documentsProvider).value ?? const [];
    return SectionCard(
      title: strings.t(L.dashFilesRecent),
      trailing: TextButton(
        onPressed: () => onNavigate(AppSection.documents),
        child: Text(strings.t('viewAll')),
      ),
      child: documents.isEmpty
          ? _EmptyLine(
              icon: Icons.folder_open_outlined,
              text: strings.t(L.dashNothingYet),
            )
          : Column(
              children: [
                for (final document in documents.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      children: [
                        Icon(
                          Icons.insert_drive_file_outlined,
                          size: 16,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            document.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  // ---------------------------------------------------------------------
  // Customizing
  // ---------------------------------------------------------------------
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: Space.s),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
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
                  fontSize: 12,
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

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.progress,
    required this.done,
    required this.planned,
    required this.events,
    required this.habitsDone,
    required this.habitsTotal,
    required this.streak,
  });

  final double progress;
  final int done;
  final int planned;
  final int events;
  final int habitsDone;
  final int habitsTotal;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final ar = s.isArabic;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final percent =
        '${Numerals.count((progress * 100).round(), isArabic: ar)}%';

    return AppCard(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        children: [
          Row(
            children: [
              AppProgressRing(
                value: progress,
                size: 92,
                stroke: 9,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Numerals.of(percent, isArabic: ar),
                      style: text.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t(S.dashProgress), style: text.titleMedium),
                    const SizedBox(height: Space.s),
                    // One paragraph, so "٢ من ٥" can never break across lines:
                    // the count is the big figure and the rest rides its
                    // baseline.
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: Numerals.count(done, isArabic: ar),
                            style: text.displaySmall?.copyWith(
                              fontSize: 28,
                              height: 1.05,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(
                            text:
                                ' ${s.t(S.dashOf)} '
                                '${Numerals.count(planned, isArabic: ar)}',
                            style: text.bodyLarge?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.t(S.dashTodayTasks),
                      style: text.bodySmall?.copyWith(color: c.textTertiary),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          Container(height: 1, color: c.divider),
          const SizedBox(height: Space.m),
          Row(
            children: [
              _MiniStat(
                icon: Icons.check_circle_outline_rounded,
                value:
                    '${Numerals.count(done, isArabic: ar)}/'
                    '${Numerals.count(planned, isArabic: ar)}',
                label: s.t(S.dashTasksDone),
                tone: c.brand,
              ),
              _MiniStat(
                icon: Icons.event_available_outlined,
                value: Numerals.count(events, isArabic: ar),
                label: s.t(S.dashEvents),
                tone: c.textSecondary,
              ),
              _MiniStat(
                icon: Icons.local_fire_department_outlined,
                value: habitsTotal == 0
                    ? '—'
                    : '${Numerals.count(habitsDone, isArabic: ar)}/'
                          '${Numerals.count(habitsTotal, isArabic: ar)}',
                label: s.t(S.dashHabits),
                // The gold itself reads 1.96 on a card; the ink of that gold
                // is the same hue taken dark enough to be read.
                tone: c.accentInk,
              ),
              _MiniStat(
                icon: Icons.bolt_rounded,
                value: Numerals.count(streak, isArabic: ar),
                label: s.t(S.dashStreak),
                tone: c.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: tone),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleSmall?.copyWith(fontSize: 14),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: c.textTertiary,
              fontSize: 10,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _AssistantCard extends StatelessWidget {
  const _AssistantCard({required this.onNavigate});

  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return AppCard(
      tone: AppCardTone.surface,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.brandSoft,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Icon(Icons.auto_awesome_rounded, color: c.brand, size: 22),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t(S.dashAssistant), style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  s.t(S.dashAssistantBody),
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          AppButton(
            label: s.t(S.dashAssistantAction),
            onPressed: () => onNavigate(AppSection.assistant),
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.sm,
          ),
        ],
      ),
    );
  }
}

/// The home-customisation sheet, opened from settings: the dashboard header
/// carries only the scanner now, and the switches needed a home.
Future<void> showCustomizeHome(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    // The switches and the order come from the provider inside the sheet: a
    // layout read once before opening it would leave the sheet drawing the
    // arrangement the user just changed.
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final strings = context.strings;
        final theme = Theme.of(context);
        final notifier = ref.read(dashboardLayoutProvider.notifier);
        final layout =
            ref.watch(dashboardLayoutProvider).value ??
            DashboardLayout.defaults;
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.m),
                child: Text(
                  strings.t(L.customizeHome),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Padding(
                // Directional, not left and right: in Arabic the hint starts
                // on the right side of the sheet.
                padding: const EdgeInsetsDirectional.only(
                  start: Space.m,
                  end: Space.m,
                  top: Space.xs,
                ),
                child: Text(
                  strings.t(L.customizeHomeHint),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: Space.s),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: Space.m),
                  itemCount: layout.order.length,
                  // The list hands over the index after the card is taken out; the layout
                  // model does that subtraction itself, so the drop goes back one.
                  onReorderItem: (from, to) =>
                      notifier.move(from, to > from ? to + 1 : to),
                  itemBuilder: (context, index) {
                    final card = layout.order[index];
                    return Card(
                      key: ValueKey(card.name),
                      child: SwitchListTile(
                        value: layout.isVisible(card),
                        onChanged: (_) => notifier.toggle(card),
                        title: Text(_dashboardCardTitle(context, card)),
                        secondary: const Icon(Icons.drag_handle),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Space.m),
                child: TextButton.icon(
                  onPressed: () => notifier.reset(),
                  icon: const Icon(Icons.restart_alt),
                  label: Text(strings.t(L.customizeHomeReset)),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

String _dashboardCardTitle(BuildContext context, DashboardWidget card) {
  final strings = context.strings;
  return switch (card) {
    DashboardWidget.balance => strings.t('totalBalance'),
    DashboardWidget.monthFlow => strings.t(L.netWorth),
    DashboardWidget.budgetLeft => strings.t('expensesByCategory'),
    DashboardWidget.recentTransactions => strings.t('recentTransactions'),
    DashboardWidget.tasksToday => strings.t(L.dashTasksToday),
    DashboardWidget.calendarToday => strings.t(L.dashCalendarToday),
    DashboardWidget.upcomingBills => strings.t(L.dashUpcomingBills),
    DashboardWidget.debts => strings.t(L.debtsTab),
    DashboardWidget.goals => strings.t(L.goalsTab),
    DashboardWidget.medications => strings.t(L.medication),
    DashboardWidget.adhkar => strings.t(L.dashAdhkarToday),
    DashboardWidget.habits => strings.t(L.dashHabitsToday),
    DashboardWidget.notes => strings.t(L.dashNotesRecent),
    DashboardWidget.files => strings.t(L.dashFilesRecent),
  };
}

/// The dashboard asks for the name the greeting uses, once, in the place the
/// greeting is: a field that saves as soon as the user types it, so the header
/// changes on the spot. The same name lives in the settings.
class _NamePrompt extends ConsumerStatefulWidget {
  const _NamePrompt({required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<_NamePrompt> createState() => _NamePromptState();
}

class _NamePromptState extends ConsumerState<_NamePrompt> {
  late final TextEditingController _field = TextEditingController(
    text: widget.settings.userName,
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final name = _field.text.trim();
    if (name.isEmpty) return;
    final repository = ref.read(settingsRepositoryProvider);
    repository.write(widget.settings.copyWith(userName: name));
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return SectionCard(
      title: strings.t(L.yourNamePrompt),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _field,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                hintText: strings.t(L.yourNameHint),
                prefixIcon: const Icon(Icons.person_outline),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          AppButton(
            label: strings.t(L.yourNameSave),
            size: AppButtonSize.sm,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

/// The way into the search, where the user starts their day.
class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final c = context.colors;
    return Semantics(
      button: true,
      label: strings.t(S.searchTitle),
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.fieldBorder,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: Radii.fieldBorder,
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  strings.t(S.searchTitle),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
