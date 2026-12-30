import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/screens_strings.dart';
import 'package:joesph/core/prayer/prayer_times.dart';
import 'package:joesph/main.dart' as app;
import 'package:material_ui/material_ui.dart';

/// Photographs the prayer card at whatever the device clock says, and checks
/// that the moment it names is the one the clock implies.
///
/// CI runs it twice: with the emulator clock set before dawn, and again after
/// dawn. Before the fix the first run announced sunrise while Fajr was still
/// ahead, which is exactly what the user photographed at 01:43.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the next prayer follows the clock', (tester) async {
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 30));

    // The first-run notification dialog sits over the whole shell and absorbs
    // the tap: without this the tab press lands on the barrier, the hit test
    // says so, and no sheet opens. Dismissing it is part of reaching the app.
    final dialog = find.byType(AlertDialog);
    if (dialog.evaluate().isNotEmpty) {
      // The copy comes from the string table, not a literal: the Arabic label
      // carries a tanween that a hand-typed copy would get wrong.
      final later = find.descendant(
        of: dialog.first,
        matching: find.text(
          AppStrings(const Locale('ar')).t(S.notificationPermissionLater),
        ),
      );
      if (later.evaluate().isNotEmpty) {
        await tester.tap(later.first);
        await tester.pumpAndSettle();
      }
    }

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    // The fifth tab is الادوات: it opens the tools sheet, which is where the
    // adhkar section is reached from. The label was المزيد before the rename,
    // and a proof that skips a missing tab carries on to a finder on an empty
    // tree: it has to say which of the three things is not there.
    final tools = find.text('الأدوات');
    if (tools.evaluate().isEmpty) {
      fail('the tools tab was not found, so the adhkar section could not be '
          'reached');
    }
    // `.last`, like the widget tests that pass: the label also appears in the
    // section list behind the bar, and `.first` tapped that copy.
    await tester.tap(tools.last);
    await tester.pumpAndSettle();
    if (find.byType(BottomSheet).evaluate().isEmpty) {
      fail('the tools sheet did not open after tapping the tools tab');
    }
    // The sheet builds its rows lazily, so the row is scrolled to before it is
    // called missing: the message has to mean the row is not in the sheet, not
    // that it is below the fold.
    final row = find.text(
      AppStrings(const Locale('ar')).t(AppSection.adhkar.labelKey),
    );
    final scroller = find
        .descendant(
          of: find.byType(BottomSheet).last,
          matching: find.byType(Scrollable),
        )
        .last;
    for (var i = 0; i < 20 && row.evaluate().isEmpty; i++) {
      await tester.drag(scroller, const Offset(0, -120));
      await tester.pumpAndSettle();
    }
    if (row.evaluate().isEmpty) {
      fail('the sheet opened but the row for the adhkar section was not found '
          'in it');
    }
    // On screen before it is pressed: the last row of the sheet sits under the
    // bottom bar until it is scrolled into view.
    await tester.ensureVisible(row.last);
    await tester.pumpAndSettle();
    await tester.tap(row.last);
    await tester.pumpAndSettle();

    // The card sits on the prayer tab, which is the third tab of the section;
    // the section opens on the adhkar tab.
    await tester.tap(find.text('الصلاة').first);
    await tester.pumpAndSettle();

    // Which line the card draws depends on the clock, so the clock is read
    // before the card is looked for. Sunrise is in the times list but it is
    // not a prayer, so the card never names it as the next prayer: between
    // dawn and sunrise the card reads «الصلاة القادمة · الظهر». A user reading
    // «القادم · الشروق» there concluded the times were wrong.
    //
    // The city defaults are the ones the app opens with on a fresh install, so
    // the expected label comes from the same calculation the screen uses.
    final now = DateTime.now();
    final times = computePrayerTimes(
      date: now,
      latitude: 31.0409,
      longitude: 31.3785,
      utcOffset: now.timeZoneOffset,
    );
    final expected = now.isBefore(times.fajr)
        ? 'الفجر'
        : now.isBefore(times.dhuhr)
        ? 'الظهر'
        : now.isBefore(times.asr)
        ? 'العصر'
        : now.isBefore(times.maghrib)
        ? 'المغرب'
        : now.isBefore(times.isha)
        ? 'العشاء'
        : 'الفجر';

    final card = find.textContaining('الصلاة القادمة');
    expect(
      card,
      findsWidgets,
      reason:
          'the prayer card has to be on screen, and at ${now.hour}:'
          '${now.minute} it names $expected',
    );

    // The line that both names the next prayer and carries the words the rule
    // gives it. Picking the first match would let the times list answer for
    // the card.
    final lines = tester
        .widgetList<Text>(card)
        .where((widget) => (widget.data ?? '').contains(expected))
        .toList();
    expect(
      lines,
      isNotEmpty,
      reason: 'at ${now.hour}:${now.minute} the next prayer is $expected, and '
          'no line on the screen says so',
    );
    final text = lines.first.data ?? '';
    expect(
      text.contains('الشروق'),
      isFalse,
      reason: 'sunrise is not a prayer and is never named as the next one',
    );

    // The exact strings on the screen, in the log, so the numbers are quoted
    // from the widget tree and not read off a picture.
    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      final data = widget.data;
      if (data == null) continue;
      if (data.contains(':') ||
          data.contains('القادم') ||
          data.contains('هـ')) {
        // ignore: avoid_print
        print('SCREEN: $data');
      }
    }

    await binding.takeScreenshot('android-52-prayer');
  });
}
