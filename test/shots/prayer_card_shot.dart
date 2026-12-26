// Renders the prayer card at the two moments the complaint was about:
// between Fajr and sunrise, and after Isha.
//
// This file does not end in _test.dart on purpose: it is a capture tool, not a
// test. Its images are rendered here, with these fonts, and a golden made on
// this machine does not match the runner's text rendering - which turned two
// capture runs into two CI failures.
//
// Run with:  flutter test --update-goldens test/shots/prayer_card_shot.dart
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/worship/prayer_tab.dart';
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
  late AppDatabase db;

  setUpAll(() async {
    // Without the real fonts every Arabic glyph renders as an empty box, and
    // a screenshot of boxes proves nothing to the person reading it.
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFont('Inter', [
      'assets/fonts/Inter-400.ttf',
      'assets/fonts/Inter-500.ttf',
      'assets/fonts/Inter-600.ttf',
      'assets/fonts/Inter-700.ttf',
      'assets/fonts/Inter-800.ttf',
    ]);
    final iconFont = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFont.existsSync()) {
      await _loadFont('MaterialIcons', [iconFont.path]);
    }
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  Future<void> shot(WidgetTester tester, DateTime moment, String name) async {
    tester.view.physicalSize = const Size(1236, 2745);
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
          todayProvider.overrideWithValue(moment),
          settingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: PrayerTab(now: moment)),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await expectLater(
      find.byType(PrayerTab),
      matchesGoldenFile('goldens/prayer-card-$name.png'),
    );
  }

  testWidgets('between Fajr and sunrise', (tester) async {
    await shot(tester, DateTime(2026, 12, 19, 6, 0), 'fajr-to-sunrise');
  });

  testWidgets('after Isha', (tester) async {
    await shot(tester, DateTime(2026, 12, 19, 23, 0), 'after-isha');
  });
}
