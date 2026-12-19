import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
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
        // No "تنبيه عند" line: the budget does not send a notification, and
        // a card that names thresholds the app never fires is a promise it
        // does not keep.
      ],
    );
  }
}
