import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/core/l10n/screens_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// What a user gets the moment they install the app: the seeded categories and
/// nothing else. Recording a transaction has to work from here, which means an
/// account can be made and used without leaving the finance screen.
///
/// Everything is asserted through what the screen shows, not through the
/// database: a read straight from drift inside a widget test waits on a real
/// timer the fake clock never runs, and the test hangs instead of failing.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });
  tearDown(() async => db.close());

  // The shell runs a live clock (the prayer countdown), so a settle that waits
  // for the tree to go quiet never returns: the frames are pumped with a bound.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('a fresh install can make an account and record a transaction', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await settle(tester);

    final strings = tester.element(find.byType(Scaffold).first).strings;

    // The finance section opens from the tools sheet.
    await tester.tap(find.text(strings.t(S.navTools)).last);
    await settle(tester);
    await tester.tap(find.text(strings.t(AppSection.finance.labelKey)).last);
    await settle(tester);

    // Nothing exists yet, and the screen says so instead of leaving the user
    // with an editor that refuses every save.
    expect(find.text(strings.t(L.noAccounts)), findsWidgets);

    await tester.tap(find.text(strings.t(L.addAccount)).first);
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'المحفظة');
    await tester.tap(find.text(strings.t(L.save)));
    await settle(tester);

    // The account is now on the finance screen.
    expect(find.text('المحفظة'), findsWidgets);
    expect(find.text(strings.t(L.noAccounts)), findsNothing);

    // And a transaction can be recorded against it.
    await tester.tap(find.byTooltip(strings.t(S.finNewTxn)));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '250');
    await settle(tester);

    // The category is the one field the user has to choose: open its menu and
    // take the first seeded expense category.
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await settle(tester);
    final items = find.byType(DropdownMenuItem<String>);
    expect(items, findsWidgets, reason: 'the category menu did not open');
    await tester.tap(items.first, warnIfMissed: false);
    await settle(tester);

    await tester.tap(find.text(strings.t(L.save)));
    await settle(tester);

    // The balance card carries the amount: the transaction was saved and it
    // reached the number the user reads.
    expect(find.textContaining('250'), findsWidgets);
    expect(find.text(strings.t(L.accountRequired)), findsNothing);
  });
}
