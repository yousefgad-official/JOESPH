import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/txn.dart';
import '../common/section_card.dart';
import '../common/transaction_tile.dart';
import 'transaction_editor_page.dart';

class TransactionsTab extends ConsumerStatefulWidget {
  const TransactionsTab({super.key});

  @override
  ConsumerState<TransactionsTab> createState() => TransactionsTabState();
}

class TransactionsTabState extends ConsumerState<TransactionsTab> {
  late String _periodKey;
  TxnType? _filter;

  @override
  void initState() {
    super.initState();
    _periodKey = ref.read(currentPeriodKeyProvider);
  }

  void addTransaction() =>
      openTransactionEditor(context, initialType: TxnType.expense);

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final txnsAsync = ref.watch(monthTransactionsByPeriodProvider(_periodKey));
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesByIdProvider);
    final locale = strings.locale.languageCode;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final month = Dates.parsePeriodKey(_periodKey) ?? DateTime.now();

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: strings.t('back'),
              onPressed: () => _shiftMonth(-1),
              icon: Icon(isRtl ? Icons.chevron_right : Icons.chevron_left),
            ),
            Expanded(
              child: Center(
                child: Text(
                  Dates.monthYear(month, locale),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: strings.t('next'),
              onPressed: () => _shiftMonth(1),
              icon: Icon(isRtl ? Icons.chevron_left : Icons.chevron_right),
            ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: Space.s,
            children: [
              ChoiceChip(
                label: Text(strings.t('all')),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              ChoiceChip(
                label: Text(strings.t('expense')),
                selected: _filter == TxnType.expense,
                onSelected: (_) => setState(() => _filter = TxnType.expense),
              ),
              ChoiceChip(
                label: Text(strings.t('income')),
                selected: _filter == TxnType.income,
                onSelected: (_) => setState(() => _filter = TxnType.income),
              ),
              ChoiceChip(
                label: Text(strings.t('transfer')),
                selected: _filter == TxnType.transfer,
                onSelected: (_) => setState(() => _filter = TxnType.transfer),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.s),
        Expanded(
          child: txnsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline,
              title: strings.t('error'),
              body: strings.t('retry'),
              action: FilledButton(
                onPressed: () => ref.invalidate(
                  monthTransactionsByPeriodProvider(_periodKey),
                ),
                child: Text(strings.t('retry')),
              ),
            ),
            data: (all) {
              final txns = _filter == null
                  ? all
                  : all.where((txn) => txn.type == _filter).toList();
              if (txns.isEmpty) {
                return EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: strings.t('noTransactionsYet'),
                  body: strings.t('noTransactionsHint'),
                  action: FilledButton.icon(
                    onPressed: addTransaction,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(strings.t('addTransaction')),
                  ),
                );
              }

              final grouped = <String, List<Txn>>{};
              for (final txn in txns) {
                final key =
                    '${Dates.periodKey(txn.occurredAt)}-${txn.occurredAt.day}';
                grouped.putIfAbsent(key, () => []).add(txn);
              }

              return ListView(
                padding: const EdgeInsets.only(bottom: Space.xl),
                children: [
                  for (final entry in grouped.entries) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: Space.s,
                        horizontal: Space.xs,
                      ),
                      child: Text(
                        Dates.fullDate(
                          entry.value.first.occurredAt,
                          locale,
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SectionCard(
                      padding: const EdgeInsets.symmetric(vertical: Space.xs),
                      child: Column(
                        children: [
                          for (final txn in entry.value)
                            TransactionTile(
                              txn: txn,
                              category: txn.categoryId == null
                                  ? null
                                  : categories[txn.categoryId],
                              account: accounts
                                  .where((a) => a.id == txn.accountId)
                                  .firstOrNull,
                              currency: currency,
                              onTap: () => openTransactionEditor(
                                context,
                                existing: txn,
                              ),
                              onDelete: () => _confirmDelete(txn),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.s),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.swap_horiz,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          strings.t('transfersNotCounted'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  void _shiftMonth(int delta) {
    final month = Dates.parsePeriodKey(_periodKey) ?? DateTime.now();
    setState(() {
      _periodKey = Dates.periodKey(DateTime(month.year, month.month + delta));
    });
  }

  Future<void> _confirmDelete(Txn txn) async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t('deleteConfirmTitle')),
        content: Text(strings.t('deleteConfirmBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(transactionRepositoryProvider).delete(txn.id);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(strings.t('deletedItem'))));
  }
}
