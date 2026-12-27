import 'package:drift/native.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/features/notes/note_editor_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('replace all changes every place the word appears', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final note = Note(
      id: 'n1',
      title: 'خطة',
      body: 'القاهرة، القاهرة، الجيزة',
      createdAt: DateTime(2026, 12, 27),
      updatedAt: DateTime(2026, 12, 27),
    );
    await DriftNoteRepository(db).save(note);
    tester.view.physicalSize = const Size(412, 1600);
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
          appSectionProvider.overrideWith(() => _NotesSection()),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('خطة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('بحث واستبدال'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'القاهرة');
    await tester.enterText(find.byType(TextField).at(2), 'الإسكندرية');
    await tester.tap(find.text('استبدل الكل'));
    await tester.pumpAndSettle();

    final editor = tester.widget<QuillEditor>(find.byType(QuillEditor));
    final text = editor.controller.document.toPlainText();
    expect(text.contains('القاهرة'), isFalse);
    expect('الإسكندرية'.allMatches(text).length, 2);
  });
}

class _NotesSection extends AppSectionNotifier {
  @override
  AppSection build() => AppSection.notes;
}
