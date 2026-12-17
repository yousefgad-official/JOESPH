import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_qr_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Every section has to open on a phone without a framework exception.
///
/// The emulator run found a card that held a scrolling list but sized itself to
/// its child: the list was handed unbounded height and the whole run failed
/// after its screenshots. This walks the real shell so a layout error in any
/// section fails here, in seconds, instead of twenty minutes into a device run.
void main() {
  late AppDatabase db;

  // The bottom bar's own labels, which differ from the full section names.
  const bottomBar = <AppSection, String>{
    AppSection.home: L.navHome,
    AppSection.finance: L.navFinance,
    AppSection.notes: L.navTasks,
    AppSection.calendar: L.navCalendar,
  };

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    // One saved code, so the QR history card lays out its list and not its
    // empty text: the list is the part that broke.
    await DriftQrRepository(
      db,
    ).record('https://github.com/yousefgad-official/JOESPH', format: 'qr');
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('every section opens on a phone with no framework exception', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // Unmount before the test ends so no ticker or timer outlives it.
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
    await tester.pumpAndSettle();

    final strings = tester.element(find.byType(Scaffold).first).strings;

    for (final section in AppSection.values) {
      final label = strings.t(section.labelKey);
      final bottomLabel = bottomBar[section];
      if (bottomLabel != null) {
        // The bar sits after the page in the tree, so its label is the last one.
        await tester.tap(find.text(strings.t(bottomLabel)).last);
      } else {
        await tester.tap(find.text(strings.t(L.more)).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
      }
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'section $section threw while it laid out',
      );
    }

    // The QR screen's history list is the one that threw: it has to show the
    // saved code, inside the card, on a phone.
    await tester.tap(find.text(strings.t(L.more)).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t(AppSection.qr.labelKey)).last);
    await tester.pumpAndSettle();
    expect(
      find.text('https://github.com/yousefgad-official/JOESPH'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
