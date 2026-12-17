import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/account.dart';
import '../common/money_text.dart';
import '../common/section_card.dart';
import 'account_editor_page.dart';

class AccountsTab extends ConsumerStatefulWidget {
  const AccountsTab({super.key});

  @override
  ConsumerState<AccountsTab> createState() => AccountsTabState();
}

class AccountsTabState extends ConsumerState<AccountsTab> {
  bool _showArchived = false;

  void addAccount() => openAccountEditor(context);

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final balancesAsync = ref.watch(accountBalancesProvider);

    return balancesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: EmptyState(
          icon: Icons.error_outline,
          title: strings.t('error'),
          body: strings.t('retry'),
          action: FilledButton(
            onPressed: () => ref.invalidate(accountBalancesProvider),
            child: Text(strings.t('retry')),
          ),
        ),
      ),
      data: (balances) {
        final visible = _showArchived
            ? balances
            : balances.where((item) => !item.account.archived).toList();
        final archivedCount = balances
            .where((item) => item.account.archived)
            .length;

        if (balances.isEmpty) {
          return EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: strings.t('noAccounts'),
            body: strings.t('noAccountsHint'),
            action: FilledButton.icon(
              onPressed: addAccount,
              icon: const Icon(Icons.add, size: 18),
              label: Text(strings.t('addAccount')),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: Space.xl),
          children: [
            if (archivedCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilterChip(
                    label: Text(strings.t('showArchived')),
                    selected: _showArchived,
                    onSelected: (value) => setState(() => _showArchived = value),
                  ),
                ),
              ),
            for (final item in visible) ...[
              _AccountCard(
                item: item,
                currency: currency,
                onEdit: () => openAccountEditor(context, existing: item.account),
                onArchive: () => ref
                    .read(accountRepositoryProvider)
                    .setArchived(
                      item.account.id,
                      archived: !item.account.archived,
                    ),
                onDelete: () => _confirmDelete(item.account),
              ),
              const SizedBox(height: Space.s),
            ],
            const SizedBox(height: Space.s),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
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
    );
  }

  Future<void> _confirmDelete(Account account) async {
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
    await ref.read(accountRepositoryProvider).delete(account.id);
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.item,
    required this.currency,
    required this.onEdit,
    required this.onArchive,
    required this.onDelete,
  });

  final AccountBalance item;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final account = item.account;
    final negative = item.balanceMinor < 0;

    return SectionCard(
      padding: const EdgeInsets.all(Space.m),
      onTap: onEdit,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _iconFor(account.type),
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
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (account.archived) ...[
                      const SizedBox(width: 6),
                      Chip(
                        label: Text(strings.t('archived')),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        labelStyle: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _typeLabel(strings, account.type),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              MoneyText(
                minor: item.balanceMinor,
                currency: currency,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: negative ? context.colors.danger : null,
                ),
              ),
              Text(
                strings.t('accountBalance'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            tooltip: strings.t('edit'),
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  onEdit();
                case 'archive':
                  onArchive();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'edit', child: Text(strings.t('edit'))),
              PopupMenuItem(
                value: 'archive',
                child: Text(
                  account.archived
                      ? strings.t('showArchived')
                      : strings.t('archive'),
                ),
              ),
              PopupMenuItem(value: 'delete', child: Text(strings.t('delete'))),
            ],
          ),
        ],
      ),
    );
  }

  IconData _iconFor(AccountType type) => switch (type) {
    AccountType.cash => Icons.payments_outlined,
    AccountType.bank => Icons.account_balance_outlined,
    AccountType.wallet => Icons.wallet_outlined,
    AccountType.savings => Icons.savings_outlined,
    AccountType.credit => Icons.credit_card_outlined,
  };

  String _typeLabel(AppStrings strings, AccountType type) => switch (type) {
    AccountType.cash => strings.t('cash'),
    AccountType.bank => strings.t('bank'),
    AccountType.wallet => strings.t('wallet'),
    AccountType.savings => strings.t('savings'),
    AccountType.credit => strings.t('credit'),
  };
}
