import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// The greeting on the home screen: it follows the clock and, once the user has
/// typed a name, calls them by it.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  Future<void> pumpAt(
    WidgetTester tester,
    DateTime now, {
    String name = '',
  }) async {
    final repository = DriftSettingsRepository(db);
    await repository.write(
      AppSettings(userName: name, themeMode: ThemeMode.dark),
    );
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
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
          todayProvider.overrideWithValue(now),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a morning greeting carries the name', (tester) async {
    await pumpAt(tester, DateTime(2026, 12, 27, 9), name: 'يوسف');
    expect(find.text('صباح الخير يا يوسف'), findsOneWidget);
  });

  testWidgets('an evening greeting carries the name too', (tester) async {
    await pumpAt(tester, DateTime(2026, 12, 27, 21), name: 'يوسف');
    expect(find.text('مساء الخير يا يوسف'), findsOneWidget);
  });

  testWidgets('with no name the greeting stands alone', (tester) async {
    await pumpAt(tester, DateTime(2026, 12, 27, 9));
    expect(find.text('صباح الخير'), findsOneWidget);
    expect(find.textContaining('يا '), findsNothing);
  });

  testWidgets('half past midnight is an evening greeting, not a morning one', (
    tester,
  ) async {
    await pumpAt(tester, DateTime(2026, 12, 27, 0, 30), name: 'يوسف');
    expect(find.text('مساء الخير يا يوسف'), findsOneWidget);
  });

  testWidgets('five in the morning is a morning greeting', (tester) async {
    await pumpAt(tester, DateTime(2026, 12, 27, 5, 15), name: 'يوسف');
    expect(find.text('صباح الخير يا يوسف'), findsOneWidget);
  });
}
