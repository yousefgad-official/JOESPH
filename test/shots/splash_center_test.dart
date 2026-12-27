// Where the splash content lands, measured rather than eyeballed.
//
// The owner reported the launch screen sitting to one side instead of centred.
// This renders the real SplashPage at phone, tablet and desktop widths in both
// directions and measures the official lock-up and the credit against the
// middle of the screen, so a shift is a failed assertion and not a matter of
// opinion.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/features/common/brand_mark.dart';
import 'package:joesph/features/splash/splash_page.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    // The families the theme and the credit ask for, by the names they ask for.
    // Without them every Arabic letter is drawn as a box, and the capture shows
    // an empty row where the credit is instead of the credit.
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _loadFont('Montserrat', [
      'assets/fonts/Montserrat-400.ttf',
      'assets/fonts/Montserrat-500.ttf',
      'assets/fonts/Montserrat-600.ttf',
      'assets/fonts/Montserrat-700.ttf',
    ]);
    await _loadFont('Cairo', ['assets/fonts/Cairo-400.ttf']);
  });

  const sizes = <String, Size>{
    'phone': Size(360, 780),
    'phone-wide': Size(412, 915),
    'tablet': Size(800, 1280),
    'desktop': Size(1440, 900),
  };

  for (final entry in sizes.entries) {
    for (final lang in ['ar', 'en']) {
      testWidgets('splash is centred on ${entry.key} in $lang', (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            theme: AppTheme.dark(languageCode: lang),
            home: const SplashPage(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 60));
        // Asset images decode asynchronously: without this the capture holds an
        // empty box where the lock-up is.
        final context = tester.element(find.byType(SplashPage));
        await tester.runAsync(() async {
          await precacheImage(
            const AssetImage('assets/brand/splash_lockup.png'),
            context,
          );
        });
        await tester.pump(const Duration(milliseconds: 60));

        final middle = entry.value.width / 2;
        for (final finder in <Finder>[
          find.byType(Image),
          find.byType(DeveloperCredit),
        ]) {
          expect(finder, findsOneWidget);
          final center = tester.getCenter(finder);
          expect(
            (center.dx - middle).abs(),
            lessThan(1.5),
            reason:
                '$finder sits at ${center.dx}, the screen middle is $middle',
          );
        }

        await expectLater(
          find.byType(SplashPage),
          matchesGoldenFile('goldens/splash-${entry.key}-$lang.png'),
        );
      });
    }
  }
}
