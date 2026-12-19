import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/features/settings/text_size_control.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the stops are the ones the slider offers, and 100% is one', () {
    expect(TextSizeControl.snap(0.85), 0.85);
    expect(TextSizeControl.snap(1.0), 1.0);
    expect(TextSizeControl.snap(1.45), 1.45);
    expect(TextSizeControl.snap(9), 1.45, reason: 'clamped to the top stop');
    expect(TextSizeControl.snap(0.1), 0.85, reason: 'clamped to the bottom');
  });

  test('the label is the value, never a rounded neighbour', () {
    for (final value in [0.85, 0.95, 1.05, 1.15, 1.25, 1.35, 1.45]) {
      expect(
        TextSizeControl.percentLabel(value, isArabic: false),
        '${(value * 100).round()}%',
      );
    }
    // 1.45 used to round to 1.5 and print 150%.
    expect(
      TextSizeControl.percentLabel(TextSizeControl.snap(1.45), isArabic: false),
      '145%',
    );
  });

  testWidgets('the slider and the number beside it agree at the top stop', (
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
          body: TextSizeControl(value: 1.45, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The screen is Arabic, so the number beside the slider is Arabic-Indic.
    expect(find.text('١٤٥%'), findsOneWidget);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.value, 1.45);
    expect(slider.max, 1.45);
  });

  testWidgets('dragging to the end asks for the top stop, not 1.5', (
    tester,
  ) async {
    double? asked;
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
          body: TextSizeControl(
            value: 0.85,
            onChanged: (value) => asked = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // In an Arabic layout the top of the range is at the left edge.
    await tester.drag(find.byType(Slider), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(asked, 1.45);
  });
}
