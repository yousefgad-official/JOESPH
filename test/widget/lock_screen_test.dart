import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/lock/pin_lock.dart';
import 'package:joesph/features/lock/lock_gate.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpLock(
    WidgetTester tester,
    VoidCallback onUnlocked, {
    String pin = '1234',
  }) async {
    final lock = PinLock.create(pin);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppStrings.supportedLocales,
        // material_ui re-exports the Material localization delegates, which is
        // what the app itself uses.
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: LockScreen(lock: lock, onUnlocked: onUnlocked),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the right PIN unlocks', (tester) async {
    var unlocked = false;
    await pumpLock(tester, () => unlocked = true);

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit).first);
      await tester.pumpAndSettle();
    }
    expect(unlocked, isTrue);
  });

  testWidgets('a wrong PIN does not unlock', (tester) async {
    var unlocked = false;
    await pumpLock(tester, () => unlocked = true);

    for (final digit in ['9', '9', '9', '9']) {
      await tester.tap(find.text(digit).first);
      await tester.pumpAndSettle();
    }
    expect(unlocked, isFalse);
  });

  int dotCount(WidgetTester tester) => tester
      .widgetList<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('pin-dots')),
          matching: find.byType(Container),
        ),
      )
      .length;

  testWidgets('the pad shows a dot per digit, and four to start with', (
    tester,
  ) async {
    var unlocked = false;
    await pumpLock(tester, () => unlocked = true, pin: '12345');
    // Four is the shortest PIN the pad accepts, so that is what it shows
    // before anything is typed.
    expect(dotCount(tester), 4);

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit).first);
      await tester.pumpAndSettle();
    }
    expect(dotCount(tester), 4);
    expect(unlocked, isFalse);

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();
    expect(dotCount(tester), 5);
    expect(unlocked, isTrue);
  });

  testWidgets('the pad lays out on a phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpLock(tester, () {});
    expect(tester.takeException(), isNull);
    expect(find.text('افتح'), findsOneWidget);
  });
}
