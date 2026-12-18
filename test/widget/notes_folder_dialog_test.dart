import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// NOTE for whoever writes the next widget test here: a page built on its own
/// inside a bare MaterialApp throws while building its text fields (seen with
/// the assistant's message box). Open screens through the real shell, the way
/// every passing widget test in this folder does, and scroll the target into
/// the tree before tapping it.
///
/// The folder dialog hands its text controller to releaseControllers(), which
/// disposes it one second after the dialog closes. Pump past that second before
/// the test ends, or the test fails on a pending timer instead of on the thing
/// it is checking.

/// Closing the folder dialog used to dispose its controller while the dialog
/// was still animating out, which threw on the next frame. The editor opens
/// the same dialog, so this walks in through it.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('closing the folder dialog does not use a disposed field', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1600);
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

    await tester.tap(find.text('الملاحظات والمهام').first);
    await tester.pumpAndSettle();

    final newNote = find.text('ملاحظة جديدة').first;
    expect(newNote, findsOneWidget, reason: 'the notes tab opens on new note');
    await tester.ensureVisible(newNote);
    await tester.pumpAndSettle();
    await tester.tap(newNote);
    await tester.pumpAndSettle();

    final newFolder = find.byIcon(Icons.create_new_folder_outlined);
    expect(newFolder, findsOneWidget, reason: 'the editor can file a note');
    await tester.ensureVisible(newFolder);
    await tester.pumpAndSettle();
    await tester.tap(newFolder);
    await tester.pumpAndSettle();

    expect(find.text('مجلد جديد'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'مشروع');
    await tester.pump();
    await tester.tap(find.text('إلغاء').last);
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason:
          'the dialog is still animating out when the caller returns, so the '
          'controller has to outlive the frame',
    );

    // The controller is released a second after the dialog closes. If that is
    // too early, the field that still listens to it throws here.
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
