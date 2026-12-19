import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/finance/budget_editor_page.dart';
import 'package:material_ui/material_ui.dart';

/// The budget editor drew four alert thresholds that stored nothing and fired
/// nothing, while the budget card named them back to the user. A control that
/// promises an alert the app cannot send is worse than a missing feature: the
/// user relies on it.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });
  tearDown(() async => db.close());

  testWidgets('the budget editor offers no alert thresholds', (tester) async {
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
          home: const BudgetEditorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Chip), findsNothing);
    for (final percent in ['50%', '75%', '90%', '100%']) {
      expect(find.text(percent), findsNothing);
    }
  });

  test('nothing in the budget screens names an alert threshold', () {
    for (final path in [
      'lib/features/finance/budget_editor_page.dart',
      'lib/features/finance/budgets_tab.dart',
      'lib/features/finance/widgets/budget_progress_card.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(
        source.contains('alertAt'),
        isFalse,
        reason: '$path still names an alert the app does not send',
      );
    }
  });
}
