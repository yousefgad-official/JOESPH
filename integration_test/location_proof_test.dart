import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/screens_strings.dart';
import 'package:joesph/features/worship/prayer_tab.dart';
import 'package:geolocator/geolocator.dart';
import 'package:joesph/main.dart' as app;
import 'package:material_ui/material_ui.dart';

/// Presses "use my location" on the real prayer screen of the real app on the
/// emulator, and photographs what the screen says afterwards.
///
/// The device state is set from the shell before each run, because the answer
/// comes from the operating system and not from the test:
///
///   granted         the permission is granted and a position is planted
///   denied          the permission is refused (the shell taps "Don't allow")
///   deniedForever   the permission is refused and marked never to be asked
///   servicesOff     location is switched off for the whole device
///
/// `--dart-define=PROOF_STATE=<state>` says which one this run is, so a run
/// that lands in the wrong state fails instead of photographing the wrong
/// thing.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const state = String.fromEnvironment('PROOF_STATE', defaultValue: 'granted');

  testWidgets('use my location: $state', (tester) async {
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 30));

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    // The first launch after an install shows the notification explanation,
    // and its barrier swallows the tap on the bar below. Dismiss it the way a
    // thumb would, then carry on.
    final prompt = find.byType(AlertDialog);
    if (prompt.evaluate().isNotEmpty) {
      final later = find.descendant(
        of: prompt.first,
        matching: find.text(
          AppStrings(const Locale('ar')).t(S.notificationPermissionLater),
        ),
      );
      if (later.evaluate().isNotEmpty) {
        await tester.tap(later.first);
        await tester.pumpAndSettle();
      }
    }

    // The tools tab is labelled «الأدوات» now; «المزيد» is the older word.
    final more = find.text('الأدوات');
    if (more.evaluate().isEmpty) {
      fail('the tools tab was not found, so the adhkar section could not be '
          'reached');
    }
    // `.last` is the bar's own copy: the label also appears in the section list
    // behind the bar, and `.first` tapped that copy, which opens nothing.
    await tester.tap(more.last);
    await tester.pumpAndSettle();
    if (find.byType(BottomSheet).evaluate().isEmpty) {
      fail('the tools sheet did not open after tapping the tools tab');
    }
    // The row belongs to the sheet, not to the bar behind it: the same icon is
    // in both, and the bar's copy sits at a point the sheet covers. The sheet's
    // own list is what scrolls, and the last row is below the fold until it
    // does.
    final sheet = find.byType(BottomSheet).last;
    final adhkarRow = find
        .descendant(
          of: sheet,
          matching: find.text(
            AppStrings(const Locale('ar')).t(AppSection.adhkar.labelKey),
          ),
        )
        .last;
    final sheetList = find
        .descendant(of: sheet, matching: find.byType(Scrollable))
        .last;
    for (var i = 0; i < 20 && adhkarRow.evaluate().isEmpty; i++) {
      await tester.drag(sheetList, const Offset(0, -120));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(adhkarRow);
    await tester.pumpAndSettle();
    await tester.tap(adhkarRow);
    await tester.pumpAndSettle();

    // The prayer card is the third tab of the section.
    await tester.tap(find.text('الصلاة').first);
    await tester.pumpAndSettle();

    final button = find.text('استخدم موقعي');
    // The city card is the last card on the tab, so it is scrolled to the way a
    // thumb would: inside the prayer tab's own list, not the tab bar above it.
    final list = find.descendant(
      of: find.byType(PrayerTab),
      matching: find.byType(Scrollable),
    );
    for (var i = 0; i < 10 && button.evaluate().isEmpty; i++) {
      await tester.drag(list.first, const Offset(0, -260));
      await tester.pumpAndSettle();
    }
    expect(button, findsOneWidget, reason: 'the city card holds the button');
    // What the device itself answers, before the app asks it anything. The
    // shell sets the state, so the run proves the state it was given instead of
    // trusting the command that set it: a state that did not stick would
    // otherwise be photographed as if it had.
    // ignore: avoid_print
    print(
      'DEVICE STATE [$state] before: '
      'permission=${await Geolocator.checkPermission()} '
      'services=${await Geolocator.isLocationServiceEnabled()}',
    );
    await binding.takeScreenshot('location-$state-1-before');

    await tester.tap(button.first);
    await tester.pump();

    // The answer comes from the operating system: a dialog, a fix, a name
    // lookup. While the permission dialog is up the activity is paused and no
    // frame is produced, so waiting on frames here hangs the run. The wait is a
    // real one, and a single frame is asked for between the waits.
    for (var i = 0; i < 18; i++) {
      await Future<void>.delayed(const Duration(seconds: 5));
      await tester.pump();
      if (find.text('بيقرا موقعك...').evaluate().isEmpty) break;
    }
    await tester.pump();
    // Same question after the wait: `denied` here means a permission dialog is
    // still on the screen and nobody answered it, which is a fault in the run
    // and not in the app.
    // ignore: avoid_print
    print(
      'DEVICE STATE [$state] after: '
      'permission=${await Geolocator.checkPermission()} '
      'services=${await Geolocator.isLocationServiceEnabled()}',
    );
    // The reason lives under the city list, so the card is brought up before
    // the picture: a screenshot that does not show the message proves nothing.
    if (state != 'granted') {
      await tester.drag(list.first, const Offset(0, -420));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    await binding.takeScreenshot('location-$state-2-after');

    // What the screen says, in the log, so a failed state names itself.
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      final data = text.data ?? '';
      if (data.contains('موقع') ||
          data.contains('الإذن') ||
          data.contains('خدمات')) {
        // ignore: avoid_print
        print('LOCATION SCREEN [$state]: $data');
      }
    }

    final expected = switch (state) {
      'granted' => 'المواقيت والقبلة محسوبة من موقعك الحالي',
      'denied' => 'الإذن مرفوض',
      'deniedForever' => 'إذن الموقع مقفول للتطبيق',
      'servicesOff' => 'خدمات الموقع مقفولة على الجهاز',
      // The permission is granted and location is on, but the device refuses
      // the request itself: the screen has to say the read failed instead of
      // waiting for ever.
      'noFix' => 'مقدرتش أقرا موقعك',
      _ => throw StateError('unknown PROOF_STATE $state'),
    };

    final note = find.textContaining(expected);
    expect(
      note,
      findsWidgets,
      reason: 'the screen has to say what the device answered: $state',
    );
    // ignore: avoid_print
    print('LOCATION PROOF $state: ${tester.widget<Text>(note.first).data}');

    if (state == 'granted') {
      // The position planted by the shell is Al Mansurah, so the calculation
      // has to match the city's own numbers.
      expect(find.textContaining('محسوبة من موقع جهازك'), findsOneWidget);
      // The point itself, in the line that names the source: a proof that shows
      // some other place proves the read happened, not that the times came from
      // the point the shell planted. 31.041 and 31.378 are Al Mansurah.
      expect(
        find.textContaining('31.041'),
        findsOneWidget,
        reason: 'the times have to be worked out from the planted point',
      );
    }
    if (state == 'deniedForever') {
      expect(find.text('افتح إعدادات التطبيق'), findsOneWidget);
    }
    if (state == 'servicesOff') {
      expect(find.text('افتح إعدادات الموقع'), findsOneWidget);
    }
  });
}
