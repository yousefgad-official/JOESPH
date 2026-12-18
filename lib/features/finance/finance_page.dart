import '../../core/brand/brand.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/page_scaffold.dart';
import 'accounts_tab.dart';
import 'budgets_tab.dart';
import 'extras_tabs.dart';
import 'reports_tab.dart';
import 'transactions_tab.dart';

/// Finance and budget: accounts, transactions, budgets and reports in one
/// section, with a single primary action that follows the open tab.
class FinancePage extends ConsumerStatefulWidget {
  const FinancePage({super.key});

  @override
  ConsumerState<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends ConsumerState<FinancePage>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(length: 7, vsync: this);

  final _accountsKey = GlobalKey<AccountsTabState>();
  final _transactionsKey = GlobalKey<TransactionsTabState>();
  final _budgetsKey = GlobalKey<BudgetsTabState>();
  final _reportsKey = GlobalKey<ReportsTabState>();

  final _debtsTab = const DebtsTab();
  final _goalsTab = const GoalsTab();
  final _recurringTab = const RecurringTab();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (!_controller.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);

    final action = switch (_controller.index) {
      0 => FilledButton.icon(
        onPressed: () => _accountsKey.currentState?.addAccount(),
        icon: const Icon(Icons.add, size: 18),
        label: Text(strings.t('addAccount')),
      ),
      1 => FilledButton.icon(
        onPressed: () => _transactionsKey.currentState?.addTransaction(),
        icon: const Icon(Icons.add, size: 18),
        label: Text(strings.t('addTransaction')),
      ),
      2 => FilledButton.icon(
        onPressed: () => _budgetsKey.currentState?.addBudget(),
        icon: const Icon(Icons.add, size: 18),
        label: Text(strings.t('addBudget')),
      ),
      3 => OutlinedButton.icon(
        onPressed: () => _reportsKey.currentState?.exportCsv(),
        icon: const Icon(Icons.download_outlined, size: 18),
        label: Text(strings.t('exportCsv')),
      ),
      4 => FilledButton.icon(
        onPressed: () => _debtsTab.addDebt(context, ref),
        icon: const Icon(Icons.add, size: 18),
        label: Text(strings.t(L.newDebt)),
      ),
      5 => FilledButton.icon(
        onPressed: () => _goalsTab.addGoal(context, ref),
        icon: const Icon(Icons.add, size: 18),
        label: Text(strings.t(L.newGoal)),
      ),
      _ => OutlinedButton.icon(
        onPressed: () => _recurringTab.addRule(context, ref),
        icon: const Icon(Icons.repeat, size: 18),
        label: Text(strings.t(L.recurringEntry)),
      ),
    };

    return PageScaffold(
      title: strings.t('finance'),
      subtitle: strings.t('transfersNotCounted'),
      actions: [action],
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TabBar(
              controller: _controller,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              labelColor: theme.colorScheme.secondary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              indicatorColor: theme.colorScheme.secondary,
              indicatorSize: TabBarIndicatorSize.label,
              // Seven tabs will not fit a phone; a tighter padding lets more of
              // them show and keeps the cut at a tab edge instead of mid-word.
              labelPadding: const EdgeInsets.symmetric(horizontal: 12),
              labelStyle: const TextStyle(
                fontFamily: Brand.fontLatin,
                fontFamilyFallback: Brand.fontFallback,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: Brand.fontLatin,
                fontFamilyFallback: Brand.fontFallback,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
              tabs: [
                Tab(text: strings.t('accounts')),
                Tab(text: strings.t('transactions')),
                Tab(text: strings.t('budgets')),
                Tab(text: strings.t('reports')),
                Tab(text: strings.t(L.debtsTab)),
                Tab(text: strings.t(L.goalsTab)),
                Tab(text: strings.t(L.recurringTab)),
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(
            child: TabBarView(
              controller: _controller,
              children: [
                AccountsTab(key: _accountsKey),
                TransactionsTab(key: _transactionsKey),
                BudgetsTab(key: _budgetsKey),
                ReportsTab(key: _reportsKey),
                _debtsTab,
                _goalsTab,
                _recurringTab,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
