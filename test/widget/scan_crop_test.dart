import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/features/documents/scan_crop_page.dart';
import 'package:material_ui/material_ui.dart';

/// A sheet of paper on a desk, photographed a little off square.
Uint8List skewedPage({int width = 300, int height = 400}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(28, 30, 36));
  for (var y = 40; y <= 360; y++) {
    final t = (y - 40) / 320;
    final left = (60 + (40 - 60) * t).round();
    final right = (240 + (260 - 240) * t).round();
    for (var x = left; x <= right; x++) {
      image.setPixelRgb(x, y, 242, 240, 232);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  Future<Uint8List?> openCrop(WidgetTester tester, Uint8List bytes) async {
    Uint8List? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  result = await ScanCropPage.open(context, bytes);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('the page outline starts on the paper, not the desk', (
    tester,
  ) async {
    await openCrop(tester, skewedPage());
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('scan-corner-$i')), findsOneWidget);
    }
    // The top left handle sits over the paper's corner, which is 60/300 across
    // and 40/400 down, not at the edge of the photo.
    final handle = tester.getCenter(find.byKey(const Key('scan-corner-0')));
    final image = tester.getRect(find.byType(Image).first);
    expect((handle.dx - image.left) / image.width, closeTo(60 / 300, 0.03));
    expect((handle.dy - image.top) / image.height, closeTo(40 / 400, 0.03));
  });

  testWidgets('straightening returns a page with the paper in it', (
    tester,
  ) async {
    final bytes = skewedPage();
    Uint8List? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await ScanCropPage.open(context, bytes);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Move a corner by hand, the way the user would when the guess is off.
    await tester.drag(
      find.byKey(const Key('scan-corner-1')),
      const Offset(-8, 4),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('قوّم'));
    await tester.pump();
    // The work runs on another isolate, so wait for it for real.
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && result == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    final straightened = img.decodeImage(result!)!;
    // The paper is 200 wide at the top and 220 at the bottom, so the result is
    // roughly the paper's own size, not the photo's 300x400.
    expect(straightened.width, lessThan(300));
    expect(straightened.height, lessThan(400));
    expect(straightened.width, greaterThan(180));
    // The corners of the straightened page are paper, not desk.
    final corner = straightened.getPixel(4, 4);
    expect(corner.r, greaterThan(150));
  });
}
