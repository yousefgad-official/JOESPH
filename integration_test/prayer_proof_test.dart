import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/app/sections.dart';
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

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    // The fifth tab is الادوات: it opens the tools sheet, which is where the
    // adhkar section is reached from. The label was المزيد before the rename.
    final more = find.text('الأدوات');
    if (more.evaluate().isNotEmpty) {
      await tester.tap(more.first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byIcon(AppSection.adhkar.icon).last);
    await tester.pumpAndSettle();

    // The card sits on the prayer tab, which is the third tab of the section;
    // the section opens on the adhkar tab.
    await tester.tap(find.text('الصلاة').first);
    await tester.pumpAndSettle();

    final card = find.textContaining('الصلاة القادمة');
    expect(card, findsWidgets, reason: 'the prayer card has to be on screen');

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
        : now.isBefore(times.sunrise)
        ? 'الشروق'
        : 'الظهر';

    final text = tester.widget<Text>(card.first).data ?? '';
    expect(
      text,
      contains(expected),
      reason: 'at ${now.hour}:${now.minute} the next moment is $expected',
    );
    // Sunrise is in the list, but it is not a prayer: the line must not call it
    // one, and every other moment must.
    if (expected == 'الشروق') {
      expect(
        text.contains('الصلاة القادمة'),
        isFalse,
        reason: 'sunrise is not a prayer; the line reads «القادم · الشروق»',
      );
      expect(text.contains('القادم'), isTrue);
    } else {
      expect(
        text.contains('الصلاة القادمة'),
        isTrue,
        reason: '$expected is a prayer',
      );
    }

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
