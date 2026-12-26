import 'package:material_ui/material_ui.dart';

import '../../../core/format/money.dart';
import '../../../core/format/numerals.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/models/budget.dart';
import '../../common/money_text.dart';

/// A budget with its spending, colour-coded by the alert threshold it reached.
class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.progress,
    required this.currency,
    this.onTap,
  });

  final BudgetProgress progress;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final strings = context.strings;

    final levelColor = switch (progress.level) {
      BudgetAlertLevel.none => colors.success,
      BudgetAlertLevel.at50 => colors.accent,
      BudgetAlertLevel.at75 => colors.warning,
      BudgetAlertLevel.at90 => colors.warning,
      BudgetAlertLevel.exceeded => colors.danger,
    };

    final title = progress.budget.isOverall
        ? strings.t('budgetOverall')
        : (progress.categoryLabel ?? strings.t('category'));

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.panelBorder,
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${Numerals.count(progress.percent, isArabic: strings.isArabic)}%',
                    style: theme.textTheme.labelLarge?.copyWith(
                      // The bar carries the threshold colour. Keep the
                      // percentage in readable body ink, since warning and
                      // accent hues are not text-safe on every surface.
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.m),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress.ratio,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(levelColor),
                ),
              ),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  Expanded(
                    child: _LabeledAmount(
                      label: strings.t('spent'),
                      minor: progress.spentMinor,
                      currency: currency,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Expanded(
                    child: _LabeledAmount(
                      label: strings.t('remaining'),
                      minor: progress.remainingMinor,
                      currency: currency,
                      color: progress.isOverBudget
                          ? colors.danger
                          : theme.colorScheme.onSurface,
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              Text(
                '${strings.t('budgetLimit')}: '
                '${Numerals.of(Money(progress.limitMinor, currency).format(), isArabic: strings.isArabic)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledAmount extends StatelessWidget {
  const _LabeledAmount({
    required this.label,
    required this.minor,
    required this.currency,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final int minor;
  final String currency;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        MoneyText(
          minor: minor,
          currency: currency,
          style: theme.textTheme.bodyMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}
