import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:drift/native.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/features/notes/note_editor_page.dart';
import 'package:material_ui/material_ui.dart';

/// The keyboard takes about a fifth of a phone screen. The editor keeps the
/// rich text and the controls under it, and with both of them fixed the column
/// overflowed by 121 pixels on the emulator: the colour row, the reminder and
/// the "turn it into a task" button sat under the keyboard.
void main() {
  testWidgets('the editor keeps its controls when the keyboard is up', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    addTearDown(db.close);
    await DriftNoteRepository(db).save(
      Note(
        id: 'n1',
        title: 'خطة الأسبوع',
        body: 'أول حاجة: مراجعة الميزانية.',
        createdAt: DateTime(2026, 12, 30),
        updatedAt: DateTime(2026, 12, 30),
      ),
    );

    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.dark),
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(languageCode: 'ar'),
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            FlutterQuillLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: NoteEditorPage(
            note: Note(
              id: 'n1',
              title: 'خطة الأسبوع',
              body: 'أول حاجة: مراجعة الميزانية.',
              createdAt: DateTime(2026, 12, 30),
              updatedAt: DateTime(2026, 12, 30),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // The keyboard: Android takes about a fifth of the screen, and the body
    // shrinks by that much.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'the controls overflowed once the keyboard was up',
    );
  });
}
