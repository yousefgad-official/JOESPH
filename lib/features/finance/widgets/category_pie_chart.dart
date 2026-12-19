import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/colors.dart';
import '../../../core/format/numerals.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/keys.dart';
import '../../../core/format/money.dart';
import '../../../domain/models/txn.dart';

/// Share of this month's spending per category.
class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({
    super.key,
    required this.spend,
    required this.currency,
    this.size = 160,
  });

  final List<CategorySpend> spend;
  final String currency;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = spend.fold<int>(0, (sum, item) => sum + item.totalMinor);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: size * 0.3,
                  startDegreeOffset: -90,
                  sections: [
                    for (final item in spend)
                      PieChartSectionData(
                        value: item.totalMinor.toDouble(),
                        color: colorFromHex(item.colorHex),
                        radius: size * 0.19,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Money(total, currency).format(withSymbol: false),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    Money.currencySymbols[currency] ?? currency,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in spend.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: colorFromHex(item.colorHex),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          // The slice for spending with no category carries an
                          // empty label; it still needs a name on screen.
                          item.categoryId.isEmpty
                              ? context.strings.t(L.uncategorised)
                              : item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        total == 0
                            ? '${Numerals.count(0, isArabic: AppStrings.of(context).isArabic)}%'
                            : '${Numerals.count((item.totalMinor * 100 / total).round(), isArabic: AppStrings.of(context).isArabic)}%',
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
