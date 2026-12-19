import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/worship/prayer_tab.dart';
import 'package:material_ui/material_ui.dart';

/// The card said «القادم · الشروق» between Fajr and sunrise, which reads as
/// wrong prayer times. It must always name the next prayer.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  Future<void> pumpAt(WidgetTester tester, DateTime moment) async {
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
          todayProvider.overrideWithValue(moment),
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: PrayerTab(now: moment)),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('between Fajr and sunrise the card names Dhuhr, not sunrise', (
    tester,
  ) async {
    await pumpAt(tester, DateTime(2026, 12, 19, 6, 0));

    expect(find.textContaining('الصلاة القادمة'), findsOneWidget);
    expect(find.textContaining('الظهر'), findsWidgets);
    expect(
      find.textContaining('الشروق'),
      findsWidgets,
      reason: 'sunrise is still in the table, as the end of Fajr',
    );
    expect(
      find.textContaining('الصلاة القادمة · الشروق'),
      findsNothing,
      reason: 'sunrise is not a prayer and is never named as one',
    );
  });

  testWidgets('after Isha the card names tomorrow Fajr', (tester) async {
    await pumpAt(tester, DateTime(2026, 12, 19, 23, 0));

    expect(find.textContaining('الصلاة القادمة'), findsOneWidget);
    expect(find.textContaining('الفجر'), findsWidgets);
    expect(find.textContaining('الشروق'), findsWidgets);
  });

  // The boundary the fix could quietly break: Fajr is minutes away, so the
  // card has to name it and not the prayer after it.
  testWidgets('a minute before Fajr the card still names Fajr', (tester) async {
    await pumpAt(tester, DateTime(2026, 12, 19, 5, 13));

    expect(find.textContaining('الصلاة القادمة'), findsOneWidget);
    expect(
      find.textContaining('الصلاة القادمة · الفجر'),
      findsOneWidget,
      reason: 'Fajr is one minute away; it is the next prayer',
    );
  });
}
