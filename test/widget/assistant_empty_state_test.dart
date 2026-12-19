import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// With nothing said yet, the assistant screen has to tell its two states
/// apart. Driven through the real app shell, the way the other widget tests
/// open a screen: a page built on its own is missing what the shell provides.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  Future<void> openAssistant(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1200);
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
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('المساعد الذكي').first);
    await tester.pumpAndSettle();
  }

  testWidgets('an unconfigured assistant says what to do', (tester) async {
    await openAssistant(tester);

    // The screen says where it stands and what to do about it: the state chip
    // reads "not set up", and the empty state carries the way to settings.
    expect(find.text('مش متظبط'), findsOneWidget);
    expect(find.text('المساعد لسه مش متظبط'), findsOneWidget);
    expect(find.text('افتح الإعدادات'), findsOneWidget);
  });
}
