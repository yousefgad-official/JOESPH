import 'package:material_ui/material_ui.dart';

import '../../core/format/colors.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/txn.dart';
import 'money_text.dart';

/// One transaction row. Tapping opens the editor; a right-click opens the same
/// actions as a menu, which is what a Windows user expects.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.txn,
    required this.category,
    required this.account,
    required this.currency,
    this.onTap,
    this.onDelete,
  });

  final Txn txn;
  final Category? category;
  final Account? account;
  final String currency;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final strings = context.strings;
    final isTransfer = txn.type == TxnType.transfer;

    final categoryColor = colorFromHex(category?.colorHex ?? '#2857EC');
    final iconColor = isTransfer
        ? theme.colorScheme.tertiary
        : colors.textPrimary;
    final icon = isTransfer
        ? Icons.swap_horiz
        : _iconFor(category?.iconKey ?? 'wallet');

    final title = isTransfer
        ? strings.t('transfer')
        : (category?.name ?? txn.payee ?? strings.t('transactions'));
    final subtitleParts = <String>[
      if (account != null) account!.name,
      Dates.dayMonth(txn.occurredAt, strings.locale.languageCode),
      if (txn.payee != null && !isTransfer && category != null) txn.payee!,
    ];

    final amountMinor = isTransfer
        ? txn.amountMinor
        : (txn.type == TxnType.income ? txn.amountMinor : -txn.amountMinor);
    final amountColor = isTransfer
        ? theme.colorScheme.onSurfaceVariant
        : (txn.type == TxnType.income ? colors.success : colors.danger);

    return InkWell(
      onTap: onTap,
      onSecondaryTap: onDelete == null
          ? null
          : () => _showContextMenu(context, onDelete!),
      borderRadius: Radii.cardBorder,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.m,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: (isTransfer ? iconColor : categoryColor).withValues(
                  alpha: 0.14,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s),
            MoneyText(
              minor: amountMinor,
              currency: currency,
              signed: !isTransfer,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: amountColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showContextMenu(BuildContext context, VoidCallback onDelete) {
    final strings = context.strings;
    final box = context.findRenderObject() as RenderBox?;
    final position = box?.localToGlobal(box.size.center(Offset.zero));
    return showMenu<String>(
      context: context,
      position: position == null
          ? null
          : RelativeRect.fromLTRB(
              position.dx,
              position.dy,
              position.dx,
              position.dy,
            ),
      items: [
        PopupMenuItem<String>(value: 'edit', child: Text(strings.t('edit'))),
        PopupMenuItem<String>(
          value: 'delete',
          child: Text(strings.t('delete')),
        ),
      ],
    ).then((value) {
      if (value == 'delete') onDelete();
    });
  }

  IconData _iconFor(String key) => switch (key) {
    'restaurant' => Icons.restaurant,
    'directions_car' => Icons.directions_car,
    'receipt_long' => Icons.receipt_long,
    'shopping_bag' => Icons.shopping_bag,
    'health_and_safety' => Icons.health_and_safety,
    'school' => Icons.school,
    'home' => Icons.home,
    'payments' => Icons.payments,
    'work' => Icons.work,
    'card_giftcard' => Icons.card_giftcard,
    'savings' => Icons.savings,
    'more_horiz' => Icons.more_horiz,
    _ => Icons.account_balance_wallet,
  };
}
