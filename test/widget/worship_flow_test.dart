import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// The adhkar and tasbeeh section, driven through the real app shell.
void main() {
  late AppDatabase db;
  final fixedNow = DateTime(2026, 12, 17, 9, 30);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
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
          todayProvider.overrideWithValue(fixedNow),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('counting a dhikr updates the day progress', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('الأذكار والتسبيح').first);
    await tester.pumpAndSettle();

    expect(find.text('رواه مسلم').first, findsOneWidget);
    expect(find.textContaining('تقدم اليوم'), findsOneWidget);

    // The first item is a single repetition, so one tap completes it and the
    // day progress moves from 0 of 6 to 1 of 6.
    await tester.tap(find.textContaining('المتبقي').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('تقدم اليوم · 1 من 6'), findsOneWidget);
    expect(find.text('أتممتها اليوم'), findsOneWidget);
  });

  testWidgets('the tasbeeh tab shows the counter, its targets and the total', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('الأذكار والتسبيح').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('المسبحة').first);
    await tester.pumpAndSettle();

    expect(find.text('اضغط للتسبيح'), findsOneWidget);
    expect(find.text('الهدف 33'), findsOneWidget);
    expect(find.text('إجمالي التسبيح'), findsOneWidget);
    expect(find.text('الجلسات'), findsOneWidget);
    expect(find.text('لا جلسات بعد'), findsOneWidget);
  });
}
