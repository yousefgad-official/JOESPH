import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/core/l10n/screens_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_qr_repository.dart';
import 'package:joesph/design/app_nav.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:material_ui/material_ui.dart';

/// Every section has to open on a phone, laid out, with no framework exception.
///
/// The emulator run found a card that held a scrolling list but sized itself to
/// its child: the list was handed unbounded height and the whole run failed
/// after its screenshots. This walks the real shell so a layout error in any
/// section fails here, in seconds, instead of twenty minutes into a device run.
void main() {
  late AppDatabase db;

  // The tabs the bar carries, with the bar's own labels. Everything else opens
  // from the tools sheet, whose label is the bar's last item.
  // The three destinations the bar carries. Search is not one of them: it
  // moved onto the home screen, where the field is the way in.
  const bottomBar = <AppSection, String>{
    AppSection.home: L.navHome,
    AppSection.assistant: L.navAssistant,
  };

  // An asset load is real file IO, which a widget test does not run: the
  // adhkar screen would sit on its spinner and the section walk would time
  // out. The library is read from the shipped file instead.
  final chapters = AdhkarLibrary.parse(
    File(AdhkarLibrary.assetPath).readAsStringSync(),
  );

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

  Future<AppStrings> pumpPhone(WidgetTester tester) async {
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
          adhkarLibraryProvider.overrideWith((ref) => chapters),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
    return tester.element(find.byType(Scaffold).first).strings;
  }

  /// Opens one section the way a thumb does: the bottom bar for the four
  /// primary destinations, the الأدوات sheet for the rest.
  Future<void> openSection(
    WidgetTester tester,
    AppStrings strings,
    AppSection section,
  ) async {
    if (section == AppSection.search) {
      // Search opens from the field on the home screen now, not from the bar.
      await tester.tap(find.text(strings.t(L.navHome)).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.t(S.searchTitle)).last);
      await tester.pumpAndSettle();
      return;
    }
    final bottomLabel = bottomBar[section];
    if (bottomLabel != null) {
      // The bar sits after the page in the tree, so its label is the last one.
      await tester.tap(find.text(strings.t(bottomLabel)).last);
    } else {
      await tester.tap(find.text(strings.t(S.navTools)).last);
      await tester.pumpAndSettle();
      // The sheet builds its rows lazily, so a section near its end does not
      // exist until the list is scrolled to it, the way a thumb would.
      final rowText = find.text(strings.t(section.labelKey));
      await tester.scrollUntilVisible(
        rowText,
        200,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.pumpAndSettle();
      await tester.tap(rowText.last);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('the bar carries four tabs and no separate agent section', (
    tester,
  ) async {
    final strings = await pumpPhone(tester);

    final bar = find.byType(AppBottomBar);
    expect(bar, findsOneWidget);
    // The agent screen is not a section at all any more: its two blocks are
    // tabs inside the assistant.
    expect(
      find.descendant(of: bar, matching: find.text(strings.t(S.agentTitle))),
      findsNothing,
      reason: 'the bar still shows ${strings.t(S.agentTitle)}',
    );
    await tester.tap(find.text(strings.t(S.navTools)).last);
    await tester.pumpAndSettle();
    expect(find.text(strings.t(S.agentTitle)), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    for (final kept in [L.navHome, L.adhkar, L.navAssistant, S.navTools]) {
      expect(
        find.descendant(of: bar, matching: find.text(strings.t(kept))),
        findsOneWidget,
        reason: 'the bar lost ${strings.t(kept)}',
      );
    }

    // The assistant is a tab, so it opens from the bar and stays on it. Its
    // own three tabs are inside: the chat, the permissions, the activity log.
    await openSection(tester, strings, AppSection.assistant);
    expect(find.byType(AppBottomBar), findsOneWidget);
    for (final tab in [S.navChat, S.agentPermissions, S.agentActivity]) {
      expect(find.text(strings.t(tab)), findsWidgets, reason: strings.t(tab));
    }
  });

  testWidgets('the bar carries the add button, and it opens the sheet', (
    tester,
  ) async {
    final strings = await pumpPhone(tester);

    // The shell handed the callback down and the bar never got it, so on a
    // phone there was no way to open the add sheet at all.
    final add = find.byIcon(Icons.add_rounded);
    expect(add, findsOneWidget, reason: 'no add button on the phone bar');

    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text(strings.t(S.addSheetTitle)), findsWidgets);
  });

  testWidgets('every section opens on a phone with no framework exception', (
    tester,
  ) async {
    final strings = await pumpPhone(tester);

    for (final section in AppSection.values) {
      await openSection(tester, strings, section);
      expect(
        tester.takeException(),
        isNull,
        reason: 'section $section threw while it laid out',
      );
    }

    // The QR screen's history list is the one that threw: it has to show the
    // saved code, inside the card, on a phone.
    await openSection(tester, strings, AppSection.qr);
    expect(
      find.text('https://github.com/yousefgad-official/JOESPH'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('no icon button on any section is smaller than a thumb', (
    tester,
  ) async {
    final strings = await pumpPhone(tester);
    // Material's own floor for a control a finger has to hit.
    const smallest = 40.0;

    for (final section in AppSection.values) {
      await openSection(tester, strings, section);
      for (final element in find.byType(IconButton).evaluate()) {
        final size = element.size!;
        final tooltip = (element.widget as IconButton).tooltip ?? 'بلا وصف';
        expect(
          size.width,
          greaterThanOrEqualTo(smallest),
          reason: 'icon button "$tooltip" in $section is ${size.width} wide',
        );
        expect(
          size.height,
          greaterThanOrEqualTo(smallest),
          reason: 'icon button "$tooltip" in $section is ${size.height} tall',
        );
      }
    }
  });
}
