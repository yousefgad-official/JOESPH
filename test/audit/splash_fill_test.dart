import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// The launch screen is one surface from edge to edge.
///
/// The gradient was painted by a DecoratedBox inside `Scaffold(body:)`. The
/// Scaffold hands its body loose constraints, the Stack kept `StackFit.loose`,
/// and so the gradient took the width of the word JOESPH instead of the screen:
/// the navy background showed as a hard-edged strip down the right, 89 logical
/// points wide, starting at 77% of the width.
///
/// Two things make this test see it. It reads the whole window, not the
/// SplashPage subtree: under the bug the page is only as wide as the word, so a
/// capture of the page alone is a picture of the part that works. And it loads
/// the shipped fonts, because the width of the word is what decides how wide the
/// gradient gets.
void main() {
  const size = Size(393, 852);
  const boundaryKey = Key('app-boundary');
  late AppDatabase db;

  Future<void> loadFont(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  setUpAll(() async {
    await loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await loadFont('Inter', [
      'assets/fonts/Inter-400.ttf',
      'assets/fonts/Inter-700.ttf',
      'assets/fonts/Inter-800.ttf',
    ]);
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('the splash surface reaches the right edge of the window', (
    tester,
  ) async {
    tester.view.physicalSize = Size(size.width * 3, size.height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            // Still on screen when the frame is read.
            splashDurationProvider.overrideWithValue(
              const Duration(seconds: 5),
            ),
            settingsProvider.overrideWith(
              (ref) => Stream.value(
                const AppSettings(languageCode: 'ar', themeMode: ThemeMode.light),
              ),
            ),
          ],
          child: const JoesphApp(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final context = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/brand/app_icon.png'), context);
    });
    await tester.pump(const Duration(milliseconds: 300));

    late Uint8List pixels;
    late int width;
    late int height;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundaryKey),
      );
      final image = await boundary.toImage();
      width = image.width;
      height = image.height;
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/splash.png').writeAsBytesSync(png!.buffer.asUint8List());
      final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      pixels = raw!.buffer.asUint8List();
    });

    int rgbAt(int x, int y) {
      final i = (y * width + x) * 4;
      return (pixels[i] << 16) | (pixels[i + 1] << 8) | pixels[i + 2];
    }

    // The Scaffold's own navy, the colour the strip was painted in.
    const navy = 0x1C1E25;

    for (final fraction in [0.1, 0.5]) {
      final y = (height * fraction).round();
      final row = <int>[
        for (var x = 0; x < width; x++)
          if (rgbAt(x, y) == navy) x,
      ];
      expect(
        row,
        isEmpty,
        reason:
            'at ${(fraction * 100).round()}% height the window is navy from '
            'x=${row.isEmpty ? 0 : row.first} of $width: the gradient stopped '
            'short of the edge',
      );
    }

    // The splash is the owner's lock-up on one flat cream surface now, so the
    // right-hand column is that surface all the way down: the background is
    // the window's, not the drawing's.
    const cream = 0xF3EFE6;
    final offColour = <int>[];
    for (var y = 0; y < height; y += 8) {
      if (rgbAt(width - 1, y) != cream) offColour.add(y);
    }
    expect(
      offColour,
      isEmpty,
      reason:
          'the last column is not the splash surface at y='
          '${offColour.isEmpty ? 0 : offColour.first} of $height',
    );

    // Let the splash hand over, so its timer is spent before the tree goes.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
