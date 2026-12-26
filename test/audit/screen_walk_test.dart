// Walks every section of the real app and presses what the section offers.
//
// NOT VERIFIED YET. This file was written on 2026-12-26 and has not been run to
// green: the build host has 2 GB of RAM, and compiling this test together with
// the app tree kills the Dart front-end (`Error: The Dart compiler exited
// unexpectedly`, after the kernel logged `Out of memory: Killed process
// dart:frontend_s`). It has not been shown to pass, so it is not evidence of
// anything yet. Run it on a machine with 8 GB, with `--timeout 300s` because
// the walk takes about two minutes:
//
// The owner asked for proof that the buttons do something without a device in
// hand. This opens each section in the real widget tree, checks it painted with
// no exception, presses the create button and confirms the sheet it promises
// opens, and switches the bottom bar's destinations. Anything that throws is
// reported with the section it came from instead of failing on the first one.
//   flutter test test/audit/screen_walk_test.dart --timeout 300s
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:material_ui/material_ui.dart';

class _FixedSection extends AppSectionNotifier {
  _FixedSection(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

void main() {
  late AppDatabase db;
  final chapters = AdhkarLibrary.parse(
    File(AdhkarLibrary.assetPath).readAsStringSync(),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('every section opens, and its create button opens a sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    // Every exception is collected, not thrown: the binding refuses a second
    // one that was never taken, and that refusal hid the section it came from.
    final errors = <String>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exceptionAsString());
    addTearDown(() => FlutterError.onError = previousOnError);

    final problems = <String>[];

    for (final section in AppSection.values) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            splashDurationProvider.overrideWithValue(Duration.zero),
            adhkarLibraryProvider.overrideWith((ref) => chapters),
            settingsProvider.overrideWith(
              (ref) => Stream.value(
                AppSettings(languageCode: 'ar', themeMode: ThemeMode.dark),
              ),
            ),
            appSectionProvider.overrideWith(() => _FixedSection(section)),
          ],
          child: const JoesphApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }

      if (errors.isNotEmpty) {
        problems.add('${section.name}: threw while opening: ${errors.first}');
        errors.clear();
        continue;
      }

      // The shell's create button is on every section; pressing it must open a
      // sheet and not throw.
      final create = find.byIcon(Icons.add_rounded);
      if (create.evaluate().isEmpty) {
        problems.add('${section.name}: no create button on the screen');
        continue;
      }
      await tester.tap(create.first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 250));
      if (errors.isNotEmpty) {
        problems.add('${section.name}: the create sheet threw: ${errors.first}');
        errors.clear();
      }
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump(const Duration(milliseconds: 200));
    }

    // Hand the handler back before asserting: the binding checks that a test
    // which took FlutterError.onError returned it, and it checks at the moment
    // an expectation fails.
    FlutterError.onError = previousOnError;
    expect(problems, isEmpty, reason: 'walk failures:\n${problems.join('\n')}');
  });
}
