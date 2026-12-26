import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/keys.dart';
import '../../../core/format/money.dart';
import '../../../core/format/numerals.dart';
import '../../../domain/models/txn.dart';

/// The id the "other" slice carries. It belongs to no category, so it can
/// never be mistaken for one when the chart is read back.
const String otherSliceId = '__other__';

/// The slices the chart draws.
///
/// The five biggest categories get their own slice and everything past them is
/// added up into one "other" slice. A chart that keeps the first five and
/// drops the rest shows a ring whose slices do not add up to the total printed
/// in its middle, and the user cannot tell whether the rest was zero.
List<CategorySpend> chartSlices(
  List<CategorySpend> spend, {
  int visible = 5,
  required String otherLabel,
  String otherColorHex = '#8A94A6',
}) {
  if (spend.length <= visible) return spend;
  final head = spend.take(visible).toList(growable: false);
  final rest = spend
      .skip(visible)
      .fold<int>(0, (sum, item) => sum + item.totalMinor);
  if (rest <= 0) return head;
  return [
    ...head,
    CategorySpend(
      categoryId: otherSliceId,
      label: otherLabel,
      colorHex: otherColorHex,
      totalMinor: rest,
    ),
  ];
}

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
    final strings = context.strings;
    final slices = chartSlices(
      spend,
      otherLabel: strings.t(L.otherCategories),
    );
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
                    for (final item in slices)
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
                    Numerals.of(
                      Money(total, currency).format(withSymbol: false),
                      isArabic: strings.isArabic,
                    ),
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
              for (final item in slices)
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
                              ? strings.t(L.uncategorised)
                              : item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        '${Numerals.count(total == 0 ? 0 : (item.totalMinor * 100 / total).round(), isArabic: strings.isArabic)}%',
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
