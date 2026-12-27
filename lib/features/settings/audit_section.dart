import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../design/app_dialog.dart';
import '../common/destructive.dart';
import '../common/toast.dart';
import '../common/section_card.dart';

/// What changed, newest first. The app records its own changes so the user can
/// check them instead of taking them on trust.
class AuditSection extends ConsumerWidget {
  const AuditSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final entries = ref.watch(auditEntriesProvider).value ?? const [];

    return SectionCard(
      title: strings.t(L.auditSection),
      trailing: entries.isEmpty
          ? null
          : TextButton(
              // Clearing is destructive, so the label carries the danger ink
              // instead of the brand colour, and the dialog asks first.
              style: TextButton.styleFrom(
                foregroundColor: destructiveTextColor(context),
              ),
              onPressed: () => _clearLog(context, ref),
              child: Text(strings.t(L.auditClear)),
            ),
      child: entries.isEmpty
          ? Text(
              strings.t(L.auditEmpty),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : Column(
              children: [
                for (final entry in entries.take(20))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          _iconFor(entry.kind),
                          size: 15,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.detail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _stamp(entry.at, isArabic: context.strings.isArabic),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (entries.length > 20)
                  Text(
                    '${strings.t(L.auditShowing)} 20',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
    );
  }

  /// Asks before the log goes, and says how much goes with it.
  ///
  /// The count comes from the repository, not from the list on screen: the
  /// list stops at twenty rows and the log can hold more.
  Future<void> _clearLog(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    final total = await ref.read(auditRepositoryProvider).count();
    if (!context.mounted) return;
    if (total == 0) {
      // Nothing to clear: say so instead of asking about zero entries.
      showToast(context, strings.t(L.auditEmpty));
      return;
    }
    final confirmed = await showAppConfirm(
      context,
      title: strings.t(L.auditClearTitle),
      message: strings
          .t(L.auditClearMessage)
          .replaceAll('{n}', Numerals.count(total, isArabic: strings.isArabic)),
      primaryLabel: strings.t(L.auditClear),
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(auditRepositoryProvider).clear();
    if (!context.mounted) return;
    showToast(context, strings.t(L.auditCleared));
  }

  static IconData _iconFor(String kind) {
    if (kind.startsWith('backup')) return Icons.shield_outlined;
    if (kind.startsWith('lock')) return Icons.lock_outline;
    if (kind.startsWith('txn')) return Icons.receipt_long_outlined;
    if (kind.startsWith('account')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (kind.startsWith('budget')) return Icons.pie_chart_outline;
    if (kind.startsWith('data')) return Icons.delete_outline;
    return Icons.history;
  }

  /// The stamp reads in the screen's own digits: the guard found a Latin
  /// "09:41 19/12" beside Arabic copy once the audit card was in its reach.
  static String _stamp(DateTime at, {required bool isArabic}) {
    String two(int value) => value.toString().padLeft(2, '0');
    // The date in the app's digits, the time from the app's one clock: twelve
    // hours with a meridiem, never 00-23.
    return Numerals.of(
      '${two(at.day)}/${two(at.month)} '
      '${Dates.time(at, isArabic ? 'ar' : 'en')}',
      isArabic: isArabic,
    );
  }
}
