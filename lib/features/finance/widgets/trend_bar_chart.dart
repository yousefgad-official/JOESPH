import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/dates.dart';
import '../../../core/format/money.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/keys.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/txn.dart';

/// The money a bar stands for, written the way every other screen writes money:
/// the app's currency, Latin digits, two decimals and a symbol.
String trendMoneyLabel(int minor, String currency) =>
    Money(minor, currency).format();

/// The same money on the axis, where the symbol would only crowd the numbers.
String trendAxisLabel(int minor, String currency) =>
    Money(minor, currency).format(withSymbol: false);

/// Income against expenses for the last months.
class TrendBarChart extends StatelessWidget {
  const TrendBarChart({
    super.key,
    required this.months,
    required this.locale,
    this.currency = Money.defaultCurrency,
    this.height = 180,
  });

  final List<MonthlyTotals> months;
  final String locale;

  /// The currency the amounts are shown in. It defaults to the app's currency
  /// so the chart can be built on its own, but every real screen passes the
  /// currency the user picked.
  final String currency;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final strings = context.strings;

    final maxMinor = months.fold<int>(0, (max, item) {
      final localMax = item.incomeMinor > item.expenseMinor
          ? item.incomeMinor
          : item.expenseMinor;
      return localMax > max ? localMax : max;
    });
    final maxY = maxMinor == 0 ? 100.0 : maxMinor / 100 * 1.15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Two bars per month need a key: without it the colours mean nothing
        // to someone seeing the chart for the first time.
        Row(
          children: [
            _LegendEntry(
              color: colors.success,
              label: strings.t(L.income),
            ),
            const SizedBox(width: 16),
            _LegendEntry(
              color: colors.danger,
              label: strings.t(L.expense),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              minY: 0,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: theme.colorScheme.outlineVariant,
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                ),
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => theme.colorScheme.surface,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      trendMoneyLabel((rod.toY * 100).round(), currency),
                      TextStyle(
                        color: rod.color ?? theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                // The grid lines were drawn against nothing: a bar could be
                // read as a shape but not as an amount.
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 52,
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) {
                      if (value <= 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          trendAxisLabel((value * 100).round(), currency),
                          textDirection: TextDirection.ltr,
                          maxLines: 1,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 9,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= months.length) {
                        return const SizedBox.shrink();
                      }
                      final period = Dates.parsePeriodKey(
                        months[index].periodKey,
                      );
                      if (period == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          Dates.monthShort(period, locale),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < months.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: months[i].incomeMinor / 100,
                        color: colors.success,
                        width: 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                      BarChartRodData(
                        toY: months[i].expenseMinor / 100,
                        color: colors.danger,
                        width: 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
      ],
    );
  }
}
