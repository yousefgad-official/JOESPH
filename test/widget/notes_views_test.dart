import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/design/design.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:material_ui/material_ui.dart';

/// The notes screen keeps four views behind four chips. A note that leaks into
/// a view it does not belong to is how a deleted note reappears, or an archived
/// one never leaves the list, so each view is checked against three notes that
/// differ in exactly one flag.
void main() {
  late AppDatabase db;

  final now = DateTime(2026, 12, 26, 20);

  Note note(
    String id,
    String title, {
    bool favorite = false,
    bool archived = false,
    DateTime? deletedAt,
  }) => Note(
    id: id,
    title: title,
    body: 'نص $title',
    favorite: favorite,
    archived: archived,
    deletedAt: deletedAt,
    createdAt: now,
    updatedAt: now,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    final notes = DriftNoteRepository(db);
    await notes.save(note('n1', 'ملاحظة عادية'));
    await notes.save(note('n2', 'ملاحظة مفضلة', favorite: true));
    await notes.save(note('n3', 'ملاحظة مؤرشفة', archived: true));
    await notes.save(
      note('n4', 'ملاحظة في السلة', deletedAt: now),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpNotes(WidgetTester tester) async {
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
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppSection.notes.icon).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the active view hides archived and trashed notes', (
    tester,
  ) async {
    await pumpNotes(tester);

    expect(find.text('ملاحظة عادية'), findsOneWidget);
    expect(find.text('ملاحظة مفضلة'), findsOneWidget);
    expect(find.text('ملاحظة مؤرشفة'), findsNothing);
    expect(find.text('ملاحظة في السلة'), findsNothing);
  });

  testWidgets('the favourites chip shows only the starred note', (
    tester,
  ) async {
    await pumpNotes(tester);

    await tester.tap(find.widgetWithText(AppChip, 'المفضلة'));
    await tester.pumpAndSettle();

    expect(find.text('ملاحظة مفضلة'), findsOneWidget);
    expect(find.text('ملاحظة عادية'), findsNothing);
    expect(find.text('ملاحظة مؤرشفة'), findsNothing);
  });

  testWidgets('the archive holds the archived note alone', (tester) async {
    await pumpNotes(tester);

    await tester.tap(find.widgetWithText(AppChip, 'مؤرشف'));
    await tester.pumpAndSettle();

    expect(find.text('ملاحظة مؤرشفة'), findsOneWidget);
    expect(find.text('ملاحظة عادية'), findsNothing);
    expect(find.text('ملاحظة مفضلة'), findsNothing);
  });

  testWidgets('the trash holds the deleted note, not the active ones', (
    tester,
  ) async {
    await pumpNotes(tester);

    await tester.tap(find.widgetWithText(AppChip, 'سلة المهملات'));
    await tester.pumpAndSettle();

    expect(find.text('ملاحظة في السلة'), findsOneWidget);
    expect(find.text('ملاحظة عادية'), findsNothing);
    expect(find.text('ملاحظة مفضلة'), findsNothing);
  });

  testWidgets('the search box finds a note by its title', (tester) async {
    await pumpNotes(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'ابحث في الملاحظات'),
      'مفضلة',
    );
    await tester.pumpAndSettle();

    expect(find.text('ملاحظة مفضلة'), findsOneWidget);
    expect(find.text('ملاحظة عادية'), findsNothing);
  });
}
