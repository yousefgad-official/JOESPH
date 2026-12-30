// Renders the note editor to PNG files, so the toolbar can be looked at.
//
// Run with: flutter test --update-goldens test/shots/notes_editor_shot_test.dart
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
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

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  // The fonts the app ships with, from the repo: an absolute path outside the
  // checkout works on one machine and fails on the runner.
  setUpAll(() async {
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
      'assets/fonts/Tajawal-ExtraBold.ttf',
    ]);
    await _loadFont('Montserrat', [
      'assets/fonts/Montserrat-400.ttf',
      'assets/fonts/Montserrat-700.ttf',
    ]);
    // The icon font ships with the SDK, not with the app: a widget test has to
    // load it or every icon renders as an empty box.
    final iconFont = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/sdk/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFont.existsSync()) {
      await _loadFont('MaterialIcons', [iconFont.path]);
    }
  });

  // Block styles live on the newline that ends the line, the way Quill
  // writes them; putting them on the words gives plain text with no shape.
  const richDelta =
      '[{"insert":"خطة الأسبوع"},{"insert":"\\n","attributes":{"header":1}},'
      '{"insert":"أول حاجة: "},{"insert":"مراجعة الميزانية","attributes":{"bold":true}},'
      '{"insert":" مع البشمهندس.\\n"},'
      '{"insert":"اتصل بالمورد"},{"insert":"\\n","attributes":{"list":"checked"}},'
      '{"insert":"ابعت الفاتورة"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
      '{"insert":"ملاحظة مهمة"},{"insert":"\\n","attributes":{"blockquote":true}},'
      '{"insert":"سطر كود"},{"insert":"\\n","attributes":{"code-block":true}}]';

  for (final variant in const [
    ('ar', ThemeMode.light),
    ('ar', ThemeMode.dark),
  ]) {
    final (lang, mode) = variant;
    testWidgets('note editor $lang ${mode.name}', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await DriftCategoryRepository(db).ensureDefaults();
      addTearDown(db.close);
      final note = Note(
        id: 'n1',
        title: 'خطة الأسبوع',
        body: 'خطة الأسبوع\nأول حاجة: مراجعة الميزانية مع البشمهندس.',
        bodyDelta: richDelta,
        createdAt: DateTime(2026, 12, 27),
        updatedAt: DateTime(2026, 12, 27),
      );
      await DriftNoteRepository(db).save(note);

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
                AppSettings(languageCode: lang, themeMode: mode),
              ),
            ),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(languageCode: lang),
            darkTheme: AppTheme.dark(languageCode: lang),
            themeMode: mode,
            locale: Locale(lang),
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: const [
              AppStrings.delegate,
              FlutterQuillLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: NoteEditorPage(note: note),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/notes-editor-$lang-${mode.name}.png'),
      );
      debugDisableShadows = true;
    });
  }
}
