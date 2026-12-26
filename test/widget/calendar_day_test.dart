import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:material_ui/material_ui.dart';

/// The calendar shows a month and the agenda of one day. Picking another day
/// has to move the agenda with it, and a day with nothing on it has to say so
/// instead of showing yesterday's events.
void main() {
  late AppDatabase db;

  // A fixed "today" so the month grid and the agenda cannot drift with the
  // machine clock. 26 December 2026.
  final today = DateTime(2026, 12, 26, 9);

  CalendarEvent event(String id, String title, DateTime start) => CalendarEvent(
    id: id,
    title: title,
    startsAt: start,
    endsAt: start.add(const Duration(hours: 1)),
    createdAt: today,
    updatedAt: today,
  );

  final events = <CalendarEvent>[
    event('e1', 'مراجعة التحاليل', DateTime(2026, 12, 26, 11)),
    event('e2', 'اجتماع المزرعة', DateTime(2026, 12, 15, 16)),
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpCalendar(WidgetTester tester) async {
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
          todayProvider.overrideWithValue(today),
          monthEventsProvider.overrideWith(
            (ref) => Stream<List<CalendarEvent>>.value(events),
          ),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppSection.calendar.icon).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the agenda opens on today, not on the whole month', (
    tester,
  ) async {
    await pumpCalendar(tester);

    expect(find.text('مراجعة التحاليل'), findsOneWidget);
    expect(find.text('اجتماع المزرعة'), findsNothing);
  });

  testWidgets('picking another day moves the agenda to that day', (
    tester,
  ) async {
    await pumpCalendar(tester);

    // Digits are Latin on every screen by the owner's decision, so the cell
    // for the 15th is the text '15'. The 15th is the one number the grid draws
    // once: the first row carries late November and the last carries January,
    // and their numbers would answer to the same tap.
    await tester.tap(find.text('15').first);
    await tester.pumpAndSettle();

    expect(find.text('اجتماع المزرعة'), findsOneWidget);
    expect(find.text('مراجعة التحاليل'), findsNothing);
  });

  testWidgets('a day with no events says so', (tester) async {
    await pumpCalendar(tester);

    await tester.tap(find.text('20').first);
    await tester.pumpAndSettle();

    expect(find.text('مفيش مواعيد اليوم ده'), findsOneWidget);
    expect(find.text('مراجعة التحاليل'), findsNothing);
    expect(find.text('اجتماع المزرعة'), findsNothing);
  });

  testWidgets('the today button comes back after wandering off', (
    tester,
  ) async {
    await pumpCalendar(tester);

    await tester.tap(find.text('15').first);
    await tester.pumpAndSettle();
    expect(find.text('اجتماع المزرعة'), findsOneWidget);

    await tester.tap(find.text('النهاردة'));
    await tester.pumpAndSettle();
    expect(find.text('مراجعة التحاليل'), findsOneWidget);
    expect(find.text('اجتماع المزرعة'), findsNothing);
  });
}
