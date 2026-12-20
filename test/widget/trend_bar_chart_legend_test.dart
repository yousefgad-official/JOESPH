import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/features/finance/widgets/trend_bar_chart.dart';
import 'package:material_ui/material_ui.dart';

/// The month chart drew two bars with no key and no amounts on the axis: a bar
/// could be read as a shape but not as a number. This is the on-screen half of
/// that guard; the money formatting is checked in trend_bar_chart_test.dart.
void main() {
  final months = [
    const MonthlyTotals(
      periodKey: '2026-10',
      incomeMinor: 500000,
      expenseMinor: 320000,
    ),
    const MonthlyTotals(
      periodKey: '2026-11',
      incomeMinor: 450000,
      expenseMinor: 400000,
    ),
  ];

  testWidgets('the chart carries a legend and numbers on its axis', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: TrendBarChart(months: months, locale: 'ar'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('دخل'), findsOneWidget, reason: 'the income bar is named');
    expect(
      find.text('مصروف'),
      findsOneWidget,
      reason: 'the expense bar is named',
    );

    final axisLabels = tester
        .widgetList<Text>(find.byType(Text))
        .where((text) => RegExp(r'^[\d,]+\.\d{2}$').hasMatch(text.data ?? ''))
        .toList();
    expect(
      axisLabels,
      isNotEmpty,
      reason: 'the grid lines need amounts next to them',
    );
    expect(
      axisLabels.every((label) => (label.style?.fontSize ?? 0) >= 12),
      isTrue,
      reason: 'report chart axis labels should be readable at 12px or larger',
    );
  });
}
