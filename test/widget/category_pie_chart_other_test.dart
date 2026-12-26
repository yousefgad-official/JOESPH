import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/domain/models/txn.dart';
import 'package:joesph/features/finance/widgets/category_pie_chart.dart';
import 'package:material_ui/material_ui.dart';

CategorySpend category(int index, int minor) => CategorySpend(
  categoryId: 'c$index',
  label: 'تصنيف $index',
  colorHex: '#2857EC',
  totalMinor: minor,
);

void main() {
  testWidgets('the sixth category is named "أخرى" on screen', (tester) async {
    final spend = [for (var i = 0; i < 7; i++) category(i, (7 - i) * 10000)];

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
          body: CategoryPieChart(spend: spend, currency: 'EGP'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('أخرى'),
      findsOneWidget,
      reason: 'the six remaining categories are named on screen, not dropped',
    );
  });
}
