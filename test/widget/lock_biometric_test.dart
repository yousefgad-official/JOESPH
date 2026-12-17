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
    WidgetTester tester, {
    required bool enabled,
    required Future<bool> Function(String) authenticate,
    required VoidCallback onUnlocked,
  }) async {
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
        home: LockScreen(
          lock: PinLock.create('1234'),
          biometricEnabled: enabled,
          authenticate: authenticate,
          onUnlocked: onUnlocked,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('no fingerprint button when the user has not enabled it', (
    tester,
  ) async {
    await pumpLock(
      tester,
      enabled: false,
      authenticate: (_) async => true,
      onUnlocked: () {},
    );
    expect(find.byIcon(Icons.fingerprint), findsNothing);
  });

  testWidgets('the fingerprint opens the app when it succeeds', (tester) async {
    var unlocked = false;
    await pumpLock(
      tester,
      enabled: true,
      authenticate: (_) async => true,
      onUnlocked: () => unlocked = true,
    );
    await tester.tap(find.byIcon(Icons.fingerprint));
    await tester.pumpAndSettle();
    expect(unlocked, isTrue);
  });

  testWidgets('a failed or cancelled fingerprint leaves the PIN in charge', (
    tester,
  ) async {
    var unlocked = false;
    await pumpLock(
      tester,
      enabled: true,
      authenticate: (_) async => false,
      onUnlocked: () => unlocked = true,
    );
    await tester.tap(find.byIcon(Icons.fingerprint));
    await tester.pumpAndSettle();
    expect(unlocked, isFalse);
    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit).first);
      await tester.pumpAndSettle();
    }
    expect(unlocked, isTrue);
  });
}
