import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/domain/models/note_attachment.dart';
import 'package:material_ui/material_ui.dart';

/// A note can carry files. The editor has to show the one way to add another,
/// and has to show the file that is already there.
void main() {
  late AppDatabase db;
  late DriftNoteRepository notes;
  late Directory scratch;

  final now = DateTime(2026, 12, 26, 23);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    notes = DriftNoteRepository(db);
    scratch = Directory.systemTemp.createTempSync('joesph-note-files');
  });

  tearDown(() async {
    await db.close();
    if (scratch.existsSync()) scratch.deleteSync(recursive: true);
  });

  Future<void> pumpApp(WidgetTester tester) async {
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

  Future<void> seed(String id, String title) async {
    await notes.save(
      Note(id: id, title: title, body: 'نص', createdAt: now, updatedAt: now),
    );
  }

  testWidgets('the editor offers a way to add an image', (tester) async {
    await seed('n1', 'ملاحظة فيها ملف');
    await pumpApp(tester);
    await tester.tap(find.text('ملاحظة فيها ملف'));
    await tester.pumpAndSettle();

    expect(find.text('إضافة صورة'), findsOneWidget);
  });

  testWidgets('a file already on the note is drawn in the editor', (
    tester,
  ) async {
    await seed('n1', 'ملاحظة فيها ملف');
    // A real file, so the row is drawn from something that exists.
    final file = File('${scratch.path}/scan.pdf')..writeAsBytesSync([1, 2, 3]);
    await notes.addAttachment(
      NoteAttachment(
        id: 'a1',
        noteId: 'n1',
        path: file.path,
        name: 'scan.pdf',
        addedAt: now,
      ),
    );

    await pumpApp(tester);
    await tester.tap(find.text('ملاحظة فيها ملف'));
    await tester.pumpAndSettle();

    // A PDF is not an image, so it gets the file icon rather than a thumbnail.
    expect(find.byIcon(Icons.insert_drive_file_outlined), findsOneWidget);
    expect(find.text('إضافة صورة'), findsOneWidget);
  });

  testWidgets('the editor offers a way to link a task', (tester) async {
    await seed('n1', 'ملاحظة مربوطة');
    await pumpApp(tester);
    await tester.tap(find.text('ملاحظة مربوطة'));
    await tester.pumpAndSettle();

    final linkChip = find.text('اربط بمهمة');
    await tester.scrollUntilVisible(
      linkChip,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(linkChip, findsOneWidget);
  });

  testWidgets('a linked task is shown on the note by its title', (tester) async {
    await seed('n1', 'ملاحظة مربوطة');
    // A real task row, so the link has something to point at.
    await db.customStatement(
      "INSERT INTO tasks (id, title, priority, status, created_at, updated_at) "
      "VALUES ('t1', 'مراجعة التقرير', 'normal', 'open', "
      "${now.millisecondsSinceEpoch}, ${now.millisecondsSinceEpoch})",
    );
    await notes.linkTask('n1', 't1');

    await pumpApp(tester);
    await tester.tap(find.text('ملاحظة مربوطة'));
    await tester.pumpAndSettle();

    // The link row sits below the body, so the editor has to be scrolled to it.
    final linkChip = find.text('اربط بمهمة');
    await tester.scrollUntilVisible(
      linkChip,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('مراجعة التقرير'), findsOneWidget);
  });

  testWidgets('a note with no files shows only the add button', (tester) async {
    await seed('n1', 'ملاحظة فاضية');
    await pumpApp(tester);
    await tester.tap(find.text('ملاحظة فاضية'));
    await tester.pumpAndSettle();

    expect(find.text('إضافة صورة'), findsOneWidget);
    expect(find.byIcon(Icons.insert_drive_file_outlined), findsNothing);
    expect(find.byIcon(Icons.broken_image_outlined), findsNothing);
  });
}
