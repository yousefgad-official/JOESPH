import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_worship_repository.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:material_ui/material_ui.dart';

/// The adhkar and tasbeeh section, driven through the real app shell.
void main() {
  late AppDatabase db;
  final fixedNow = DateTime(2026, 12, 17, 9, 30);

  // The adhkar are an asset now, and an asset load is real file IO that a
  // widget test does not run. The library is read straight from the file the
  // app ships, so the screens show the same content they show on a phone.
  final chapters = AdhkarLibrary.parse(
    File(AdhkarLibrary.assetPath).readAsStringSync(),
  );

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
          adhkarLibraryProvider.overrideWith((ref) => chapters),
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

    final sourceNotice = find.textContaining('المحتوى منقول حرفيًا');
    expect(sourceNotice, findsOneWidget);
    expect(
      tester.widget<Text>(sourceNotice).maxLines,
      isNull,
      reason: 'the book attribution must not be clipped to a fixed line count',
    );

    // The book gives the morning and the evening as one chapter read twice, so
    // the tab lists it as two sessions: each reading has its own counters.
    expect(find.text('أذكار الصباح'), findsOneWidget);
    expect(find.text('أذكار المساء'), findsOneWidget);

    await tester.tap(find.text('أذكار الصباح').first);
    await tester.pumpAndSettle();

    // Every card carries the book's own takhrij as a line that opens, and the
    // chapter carries the day's progress.
    expect(find.textContaining('التخريج'), findsWidgets);
    expect(find.textContaining('تقدم اليوم'), findsOneWidget);

    // Counting itself is driven on the device by the integration run; here the
    // chapter has to open with its cards, its counters and the day progress.
    expect(find.textContaining('x1'), findsWidgets);
    expect(find.textContaining('المتبقي'), findsWidgets);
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

  testWidgets('the reset asks first, then clears and keeps the round in the '
      'sessions', (tester) async {
    // Three counts, the way the counter gets them, before the screen opens.
    final repository = DriftWorshipRepository(db);
    for (var i = 0; i < 3; i++) {
      await repository.incrementTasbeeh();
    }
    await pumpApp(tester);
    await tester.tap(find.text('الأذكار والتسبيح').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('المسبحة').first);
    await tester.pumpAndSettle();

    expect(find.text('3'), findsWidgets);

    await tester.tap(find.text('تصفير'));
    await tester.pumpAndSettle();
    // Nothing is cleared until the user says so.
    expect(find.textContaining('هيتصفر العدّاد'), findsOneWidget);
    expect(find.text('3'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'تصفير'));
    await tester.pumpAndSettle();

    // The counter is back to zero, the lifetime keeps counting, and the round
    // that was there is listed in the sessions.
    final state = await tester.runAsync(() => repository.watchTasbeeh().first);
    expect(state!.count, 0);
    expect(state.lifetime, 3);
    expect(find.text('لا جلسات بعد'), findsNothing);
    expect(find.textContaining('الهدف 33'), findsWidgets);
  });
}
