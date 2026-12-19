import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/section_card.dart';
import 'budget_editor_page.dart';
import 'widgets/budget_progress_card.dart';

class BudgetsTab extends ConsumerStatefulWidget {
  const BudgetsTab({super.key});

  @override
  ConsumerState<BudgetsTab> createState() => BudgetsTabState();
}

class BudgetsTabState extends ConsumerState<BudgetsTab> {
  void addBudget() => openBudgetEditor(context);

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final currency = ref.watch(currencyProvider);
    final progress = ref.watch(budgetProgressProvider);

    if (progress.isEmpty) {
      return EmptyState(
        icon: Icons.track_changes_outlined,
        title: strings.t('noBudgets'),
        body: strings.t('noBudgetsHint'),
        action: FilledButton.icon(
          onPressed: addBudget,
          icon: const Icon(Icons.add, size: 18),
          label: Text(strings.t('addBudget')),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      children: [
        for (final item in progress) ...[
          BudgetProgressCard(
            progress: item,
            currency: currency,
            onTap: () =>
                openBudgetEditor(context, existing: item.budget),
          ),
          const SizedBox(height: Space.s),
        ],
        // The thresholds are real: BudgetAlertLevel holds them and
        // BudgetAlertWatcher, mounted in the shell, raises the pill and the
        // system notification when one is crossed. The line says so plainly
        // instead of listing numbers with no verb.
        const SizedBox(height: Space.s),
        Row(
          children: [
            Icon(
              Icons.notifications_active_outlined,
              size: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                Numerals.of(
                  strings.t(L.budgetAlertPromise),
                  isArabic: strings.isArabic,
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
