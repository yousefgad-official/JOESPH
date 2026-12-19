import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_event_repository.dart';
import 'package:joesph/domain/models/calendar_event.dart';
import 'package:material_ui/material_ui.dart';

/// The home card says "today". Browsing another month in the calendar used to
/// empty it.
void main() {
  late AppDatabase db;
  final today = DateTime(2026, 12, 18, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    final start = DateTime(2026, 12, 18, 17);
    await DriftEventRepository(db).save(
      CalendarEvent(
        id: 'e1',
        title: 'موعد طبيب الأسنان',
        startsAt: start,
        endsAt: start.add(const Duration(hours: 1)),
        createdAt: today,
        updatedAt: today,
      ),
    );
  });

  tearDown(() async => db.close());

  testWidgets('the today card survives a look at another month', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        splashDurationProvider.overrideWithValue(Duration.zero),
        todayProvider.overrideWithValue(today),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The home list builds lazily, and after the merge the calendar card is the
    // sixth one down. The window is tall enough to hold it, so the card is
    // really built and the assertion below is about the card, not the viewport.
    expect(find.text('موعد طبيب الأسنان'), findsOneWidget);

    // The calendar screen browsed to March.
    container.read(calendarMonthProvider.notifier).set(DateTime(2027, 3, 1));
    await tester.pumpAndSettle();

    expect(
      find.text('موعد طبيب الأسنان'),
      findsOneWidget,
      reason: 'the home card is about today, not about the month on screen',
    );
  });
}
