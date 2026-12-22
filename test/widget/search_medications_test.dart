import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_medication_repository.dart';
import 'package:joesph/domain/models/medication.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/search/search_page.dart';
import 'package:material_ui/material_ui.dart';

/// A medicine the user added is a thing they look for by name.
///
/// The search screen used to say, in its own words, that medication was not
/// indexed at all. It is now a group like any other.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('a medicine is found by its name', (tester) async {
    await DriftMedicationRepository(db).saveMedication(
      Medication(
        id: 'med-1',
        name: 'باراسيتامول',
        dose: '٥٠٠ مجم',
        times: const ['08:00'],
        startDate: DateTime(2026, 12, 1),
        createdAt: DateTime(2026, 12, 1),
      ),
    );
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
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(body: SearchPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'باراسيتامول');
    await tester.pumpAndSettle();

    expect(find.text('باراسيتامول'), findsWidgets);
    expect(find.text('الأدوية (1)'), findsOneWidget);
    expect(
      find.text('مش متاح للبحث دلوقتي: الأذكار، العادات — مفيش فهرس بحث ليهم لسه.'),
      findsOneWidget,
    );
  });
}
