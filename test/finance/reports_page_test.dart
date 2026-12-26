// The monthly report and its exports were written and unreachable: nothing in
// the app opened this screen. The finance header has the button now, and this
// test presses it.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

class _Section extends AppSectionNotifier {
  _Section(this.section);
  final AppSection section;

  @override
  AppSection build() => section;
}

void main() {
  testWidgets('the finance header opens the monthly report', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1179, 2556);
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
          todayProvider.overrideWithValue(DateTime(2026, 12, 19, 9, 41)),
          appSectionProvider.overrideWith(() => _Section(AppSection.finance)),
        ],
        child: const JoesphApp(),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }

    final strings = tester.element(find.byType(Scaffold).first).strings;
    await tester.tap(find.byTooltip(strings.t(L.reports)).first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }

    // The page is there, with both exports on it.
    expect(find.text(strings.t(L.reports)), findsWidgets);
    // The report itself, and the digit inside "last 6 months" is Latin like
    // every other digit in the app.
    expect(find.text('آخر 6 أشهر'), findsWidgets);
    expect(find.text('آخر ٦ أشهر'), findsNothing);

    // The exports sit further down the list.
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(strings.t(L.exportXlsx)), findsWidgets);
  });
}
