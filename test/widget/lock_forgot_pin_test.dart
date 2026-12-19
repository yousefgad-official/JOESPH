import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:drift/native.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/core/lock/pin_lock.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/lock/lock_gate.dart';
import 'package:material_ui/material_ui.dart';

/// A forgotten PIN needs a way out, and the way out has to say what it costs
/// before it does it: there is no identity on a server, so the only honest door
/// is to delete what the lock is guarding.
void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
  });

  tearDown(() async => db.close());

  Widget wrap(Widget child) => MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: AppStrings.supportedLocales,
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );

  Future<void> pumpLock(
    WidgetTester tester, {
    required Future<void> Function() onForgotten,
  }) async {
    await tester.pumpWidget(
      wrap(
        LockScreen(
          lock: PinLock.create('1234'),
          onUnlocked: () {},
          onForgotten: onForgotten,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the lock screen offers a way out of a forgotten PIN', (
    tester,
  ) async {
    await pumpLock(tester, onForgotten: () async {});
    expect(find.text(AppStrings(const Locale('ar')).t(L.lockForgot)), findsOne);
  });

  testWidgets('the way out needs the word typed before it opens', (
    tester,
  ) async {
    var wiped = 0;
    await pumpLock(tester, onForgotten: () async => wiped++);

    await tester.tap(find.text(AppStrings(const Locale('ar')).t(L.lockForgot)));
    await tester.pumpAndSettle();

    // The cost is stated before anything is deleted.
    expect(
      find.text(AppStrings(const Locale('ar')).t(L.lockForgotTitle)),
      findsOne,
    );
    expect(
      find.text(AppStrings(const Locale('ar')).t(L.lockForgotBody)),
      findsOne,
    );

    FilledButton confirm() => tester.widget<FilledButton>(
      find.byKey(const ValueKey('forgot-pin-confirm')),
    );

    expect(
      confirm().onPressed,
      isNull,
      reason: 'an untapped dialog must not be able to delete everything',
    );

    await tester.enterText(
      find.byKey(const ValueKey('forgot-pin-word')),
      'مش عايز',
    );
    await tester.pumpAndSettle();
    expect(confirm().onPressed, isNull, reason: 'the wrong word is not consent');
    expect(wiped, 0);

    await tester.enterText(find.byKey(const ValueKey('forgot-pin-word')), 'مسح');
    await tester.pumpAndSettle();
    expect(confirm().onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('forgot-pin-confirm')));
    await tester.pumpAndSettle();
    expect(wiped, 1);
  });

  testWidgets('confirming takes the lock off the app', (tester) async {
    await settings.write(
      const AppSettings(pinHash: 'hash', pinSalt: 'salt'),
    );
    expect((await settings.read()).hasLock, isTrue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          settingsRepositoryProvider.overrideWithValue(settings),
        ],
        child: wrap(
          const LockGate(child: Text('المحتوى', textDirection: TextDirection.rtl)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The lock is up, so the records behind it are not on screen.
    expect(find.text('المحتوى'), findsNothing);

    await tester.tap(find.text(AppStrings(const Locale('ar')).t(L.lockForgot)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('forgot-pin-word')), 'مسح');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('forgot-pin-confirm')));
    await tester.pumpAndSettle();

    expect(
      (await settings.read()).hasLock,
      isFalse,
      reason: 'the PIN goes with the data it was guarding',
    );
    expect(find.text('المحتوى'), findsOne);

    // Tear the scope down inside the test so drift's stream store cancels its
    // pending timer here and not after the tree is gone.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
